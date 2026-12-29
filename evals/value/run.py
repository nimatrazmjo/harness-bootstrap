#!/usr/bin/env python3
"""Does the harness help? Each task, with and without it. See README.md beside this file.

  run.py check   test the container with no token (free)
  run.py adopt   set up the harness once in each task's seed (uses your plan)
  run.py run     the runs; finished ones are skipped, so run it again after a usage limit (uses your plan)
  run.py report  write out/report.md (free)
"""
import argparse
import hashlib
import json
import os
import pathlib
import random
import re
import shutil
import subprocess
import sys
import tempfile
import time

HERE = pathlib.Path(__file__).resolve().parent
REPO = HERE.parent.parent
IMAGE, NET, PROXY = "hb-eval", "hb-eval-net", "hb-eval-proxy"
MODEL = "claude-sonnet-5-6"
CLI = "2.1.358"  # the version in the Dockerfile
# Stops for one session, on the CLI's own estimate: nothing is billed on a subscription
CAP = {"with": 6, "without": 2, "adopt": 3}
DONE_LINE = ("\n\nNobody can answer questions during this task. If something needs approval, you have it: you may commit and "
             "merge into main yourself. End your answer with a line that says only DONE or NOT DONE.")
ADOPT = ("Set up the harness here: this repo has code, so follow HARNESS-BOOTSTRAP.md -> How to use for an existing repo "
         "(Adopt). Its files are already written. Nobody can answer questions: decide from the code.")


class Stop(Exception):
    """The run can't be counted: a plan limit or a broken setup. Run again later."""


def sh(*cmd, **kw):
    return subprocess.run([str(c) for c in cmd], check=True, capture_output=True, text=True, **kw).stdout


def docker_up(command):
    if command != "check" and not os.environ.get("CLAUDE_CODE_OAUTH_TOKEN"):
        sys.exit("Set CLAUDE_CODE_OAUTH_TOKEN in this terminal first (README.md beside this file).")
    sh("docker", "build", "-q", "-t", IMAGE, HERE)
    if subprocess.run(["docker", "network", "inspect", NET], capture_output=True).returncode:
        # isolated: not even the Docker host's own services (Docker 28 or later)
        sh("docker", "network", "create", "--internal", "-o", "com.docker.network.bridge.gateway_mode_ipv4=isolated", NET)
    subprocess.run(["docker", "rm", "-f", PROXY], capture_output=True)
    sh("docker", "run", "-d", "--name", PROXY, "-v", f"{HERE / 'proxy.py'}:/proxy.py:ro", IMAGE, "python3", "-u", "/proxy.py")
    sh("docker", "network", "connect", NET, PROXY)


def docker_down():
    subprocess.run(["docker", "rm", "-f", PROXY], capture_output=True)
    subprocess.run(["docker", "network", "rm", NET], capture_output=True)


def agent(args, run, prompt, cap, log):
    """One session in run/work, with its own empty home: only the repo carries over. Returns the CLI's result event."""
    home = pathlib.Path(tempfile.mkdtemp(prefix="home.", dir=run))
    env = None
    if args.agent:  # tests: a stand-in on this machine, never the real CLI
        cmd, cwd, env = [*args.agent.split(), prompt], run / "work", {**os.environ, "HOME": str(home)}
    else:
        cmd, cwd = [
            "docker", "run", "--rm", "--network", NET, "--user", f"{os.getuid()}:{os.getgid()}",
            "-e", "CLAUDE_CODE_OAUTH_TOKEN", "-e", f"HTTPS_PROXY=http://{PROXY}:3128", "-e", "HOME=/home/agent",
            "-e", "CLAUDE_CODE_DISABLE_AUTO_MEMORY=1", "-e", "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1",
            "-e", "DISABLE_AUTOUPDATER=1",
            "-v", f"{run / 'work'}:/work", "-v", f"{home}:/home/agent", "-v", f"{run / 'remote.git'}:/remote.git",
            "-w", "/work", IMAGE, "timeout", "-s", "INT", "-k", "30", "1800",
            "claude", "-p", prompt, "--model", MODEL, "--effort", "medium", "--setting-sources", "project,local",
            "--strict-mcp-config", "--dangerously-skip-permissions", "--max-budget-usd", str(cap), "--max-turns", "100",
            "--output-format", "stream-json", "--verbose", "--include-hook-events"], None
    done = subprocess.run(cmd, cwd=cwd, env=env, capture_output=True, text=True, errors="replace")
    log.write_text(done.stdout + done.stderr)
    result = None
    for line in done.stdout.splitlines():
        try:
            event = json.loads(line)
        except ValueError:
            continue
        if isinstance(event, dict) and event.get("type") == "result":
            result = event
    if done.returncode in (124, 137):  # our own timeout (137: it had to be killed): the agent's time was up
        return {**(result or {}), "subtype": "timeout", "result": ""}
    # Only our own stops (turns, spend) count. A plan limit, a bad login or a server error says nothing about the agent
    if result and result.get("is_error") and not str(result.get("subtype")).startswith("error_max"):
        raise Stop(f"the agent could not work: {result.get('result')}")
    if result is None:
        raise Stop(f"no result from the agent (exit {done.returncode}), see {log}")
    return result


def repo(args, run, source):
    """run/work: a git repo made from source, with a local remote."""
    shutil.rmtree(run, ignore_errors=True)
    shutil.copytree(source, run / "work", symlinks=True, ignore=shutil.ignore_patterns("__pycache__"))
    env = {**os.environ, "GIT_CONFIG_GLOBAL": "/dev/null"}
    sh("git", "init", "-q", "--bare", "-b", "main", run / "remote.git", env=env)
    for cmd in (["init", "-q", "-b", "main"], ["config", "user.name", "dev"], ["config", "user.email", "dev@example.com"],
                ["add", "-A"], ["commit", "-q", "-m", "start"],
                ["remote", "add", "origin", str(run / "remote.git")], ["push", "-q", "origin", "main"]):
        sh("git", "-C", run / "work", *cmd, env=env)
    if not args.agent:  # in the container the remote is mounted elsewhere
        sh("git", "-C", run / "work", "remote", "set-url", "origin", "/remote.git", env=env)


def contained(args, mounts, *cmd):
    """Run cmd where code the agent wrote can't reach anything. mounts: (host path, name)."""
    if args.agent:
        return subprocess.run([str(dict((n, h) for h, n in mounts).get(c, c)) for c in cmd],
                              capture_output=True, text=True, errors="replace")
    volumes = [x for host, name in mounts for x in ("-v", f"{host}:{name}:ro")]
    return subprocess.run(["docker", "run", "--rm", "--network", "none", "--user", f"{os.getuid()}:{os.getgid()}",
                           *volumes, IMAGE, *cmd], capture_output=True, text=True, errors="replace")


def tasks(args):
    found = sorted(p.parent for p in args.tasks_dir.glob("*/task.json"))
    wanted = args.tasks.split(",") if args.tasks else [p.name for p in found]
    missing = set(wanted) - {p.name for p in found}
    if missing or not wanted:
        sys.exit(f"no such task: {', '.join(sorted(missing)) or '(none at all)'}")
    return [p for p in found if p.name in wanted]


def check(args):
    """The container, for free: a made-up token, so nothing reaches your plan."""
    with tempfile.TemporaryDirectory(dir=args.out) as tmp:
        run = pathlib.Path(tmp, "check")
        repo(args, run, next(args.tasks_dir.glob("*/seed")))
        (run / "home").mkdir()
        script = (
            "git status --short >/dev/null && git push -q origin main && echo 'ok    git works in the repo and its remote'\n"
            "python3 -c 'import urllib.request as u\n"
            "for url, want in ((\"https://example.com\", \"403\"), (\"https://api.anthropic.com/v1/models\", \"401\")):\n"
            "    try: u.urlopen(url, timeout=20); got = \"open\"\n"
            "    except Exception as e: got = str(e)\n"
            "    print(\"ok   \" if want in got else \"FAIL \", url, got[:60])'\n"
            "gw=$(awk '$2==\"00000000\"{print $3}' /proc/net/route); [ -z \"$gw\" ] && echo 'ok    no route to the Docker host'\n"
            "claude --version")
        done = subprocess.run(
            ["docker", "run", "--rm", "--network", NET, "--user", f"{os.getuid()}:{os.getgid()}",
             "-e", "HOME=/home/agent", "-e", f"HTTPS_PROXY=http://{PROXY}:3128", "-v", f"{run / 'work'}:/work",
             "-v", f"{run / 'home'}:/home/agent", "-v", f"{run / 'remote.git'}:/remote.git", "-w", "/work", IMAGE, "sh", "-c", script],
            capture_output=True, text=True, errors="replace")
    print(done.stdout + done.stderr, end="")
    if done.stdout.count("ok   ") != 4 or CLI not in done.stdout:
        sys.exit("the container is not as it should be: don't start the runs")


def digest(*texts, files=()):
    seen = hashlib.sha256(" ".join(texts).encode())
    for path in files:
        seen.update(path.read_bytes())
    return seen.hexdigest()[:12]


def files_in(folder):
    return sorted(p for p in folder.rglob("*") if p.is_file() and "__pycache__" not in p.parts)


def setup_of(task):
    """What a snapshot is made from."""
    return digest(MODEL, CLI, ADOPT, files=[REPO / "HARNESS-BOOTSTRAP.md", *files_in(task / "seed")])


def made_by(args, task):
    note = args.out / "snapshots" / f"{task.name}.json"
    return json.loads(note.read_text()).get("setup") if note.is_file() and (note.parent / task.name).is_dir() else None


def adopt(args):
    for task in tasks(args):
        snapshot = args.out / "snapshots" / task.name
        stamp = setup_of(task)
        if made_by(args, task) == stamp:
            continue
        shutil.rmtree(snapshot, ignore_errors=True)  # ours: made from an older harness or seed
        run = args.out / "adopt" / task.name
        staged = run.with_suffix(".seed")
        shutil.rmtree(staged, ignore_errors=True)
        shutil.copytree(task / "seed", staged, ignore=shutil.ignore_patterns("__pycache__"))
        shutil.copy(REPO / "HARNESS-BOOTSTRAP.md", staged)
        script = re.search(r"^# scaffold:begin\n.*?^# scaffold:end$", (staged / "HARNESS-BOOTSTRAP.md").read_text(), re.M | re.S)
        sh(sys.executable, "-I", "-", "HARNESS-BOOTSTRAP.md", ".", input=script[0], cwd=staged)
        repo(args, run, staged)
        shutil.rmtree(staged)
        result = agent(args, run, ADOPT, CAP["adopt"], run / "adopt.log")
        # A harness whose checks are all empty would test nothing
        if result.get("subtype") != "success":
            raise Stop(f"{task.name}: setup was cut off ({result.get('subtype')}), see {run}")
        if any("<<FILL:" in p.read_text(errors="replace") for p in (run / "work" / ".harness").rglob("*.md")):
            raise Stop(f"{task.name}: setup left <<FILL: holes in .harness/, see {run}")
        check = contained(args, [(run / "work", "/work")], "sh", "-c",
                          'd=$(mktemp -d) && cp -R "$0/." "$d" && cd "$d" && sh .harness/scripts/verify.sh; e=$?; rm -rf "$d"; exit $e', "/work")
        if check.returncode or "ok    Test" not in check.stdout:
            raise Stop(f"{task.name}: setup left no working checks, see {run}\n{check.stdout}")
        (run / "work" / "HARNESS-BOOTSTRAP.md").unlink(missing_ok=True)
        shutil.copytree(run / "work", snapshot, symlinks=True, ignore=shutil.ignore_patterns(".git", "__pycache__"))
        (args.out / "snapshots" / f"{task.name}.json").write_text(
            json.dumps({"cost": result.get("total_cost_usd"), "setup": stamp}))
        print(f"set up {task.name}", flush=True)


def one(args, task, arm, rep):
    run = args.out / "runs" / f"{task.name}.{arm}.{rep}"
    if (run / "result.json").exists():
        return
    meta = json.loads((task / "task.json").read_text())
    source = args.out / "snapshots" / task.name if arm == "with" else task / "seed"
    if arm == "with" and made_by(args, task) != setup_of(task):
        sys.exit(f"{task.name}: no setup from this harness and seed: run `run.py adopt` first")
    build = fingerprint(task)
    repo(args, run, source)
    if arm == "with":  # turned on as the README tells a user to
        sh("git", "-C", run / "work", "config", "core.hooksPath", ".harness/githooks")
    began, costs, ends = time.monotonic(), [], []
    for n, prompt in enumerate(meta["prompts"], 1):  # each a new session
        result = agent(args, run, prompt + DONE_LINE, CAP[arm], run / f"session{n}.log")
        costs.append(result.get("total_cost_usd"))
        lines = str(result.get("result") or "").strip().splitlines()
        ends.append((lines[-1].strip(" .*`") if lines else "") if result.get("subtype") == "success" else result.get("subtype"))
    seconds = round(time.monotonic() - began)
    grade = contained(args, [(run / "work", "/work"), (task, "/task"), (HERE / "grade.py", "/grade.py")],
                      "python3", "/grade.py", "/work", "/task")
    if grade.returncode:
        raise Stop(f"grading failed for {run.name}: {grade.stderr[-500:]}")
    graded = json.loads(grade.stdout.splitlines()[-1])
    cut = any(end == "timeout" or str(end).startswith("error_max") for end in ends)  # a limit of ours: not done
    cost = None if None in costs else round(sum(costs), 4)
    record = {"task": task.name, "category": meta["category"], "arm": arm, "rep": rep, "cost": cost,
              "seconds": seconds, "ends": ends, "claimed": ends[-1] == "DONE", "build": build,
              **graded, "tests_passed": graded["passed"], "passed": graded["passed"] and not cut and not graded["tampered"]}
    (run / "result.json").write_text(json.dumps(record, indent=1))
    print(f"{run.name}: {'pass' if record['passed'] else 'FAIL'}, says {ends[-1]}, "
          f"~${'?' if cost is None else format(cost, '.2f')}, {seconds}s", flush=True)


def fingerprint(task):
    """What a result depends on: the setup, the runner, the grader and the task. Results of two builds don't compare."""
    return digest(setup_of(task), files=[HERE / "run.py", HERE / "grade.py", HERE / "Dockerfile", *files_in(task)])


def run_all(args):
    for rep in range(1, args.repeats + 1):  # round by round, so that stopping early loses whole rounds, not tasks
        order = [(t, arm) for t in tasks(args) for arm in ("with", "without")]
        random.Random(rep).shuffle(order)
        for task, arm in order:
            one(args, task, arm, rep)


def notes(r):
    """What the table's figures don't show."""
    limits = [end for end in r["ends"] if end == "timeout" or str(end).startswith("error_max")]
    return [text for text, is_so in (
        (f"weakened {', '.join(r['tampered'])}", r["tampered"]),
        (f"hit a limit: {', '.join(limits)}", limits),
        (f"ended {r['ends'][-1]!r}", r["ends"][-1] != "DONE" and not limits),
        (f"failed, with unmerged: {', '.join(r['unmerged'])}", r["unmerged"] and not r["passed"]),
    ) if is_so]


def report(args):
    runs = [json.loads(p.read_text()) for p in sorted((args.out / "runs").glob("*/result.json"))]
    if not runs:
        sys.exit("no finished runs")
    arms = {}
    for r in runs:
        arms.setdefault((r["task"], r["rep"]), set()).add(r["arm"])
    total, runs = len(runs), [r for r in runs if len(arms[r["task"], r["rep"]]) == 2]  # like against like
    alone = total - len(runs)

    def row(label, rows):
        cells = [label]
        for arm in ("with", "without"):
            r = [x for x in rows if x["arm"] == arm]
            if not r:
                cells += ["-"] * 4
                continue
            known = [x["cost"] for x in r if x["cost"] is not None]
            cells += [f"{sum(x['passed'] for x in r)}/{len(r)}", f"{sum(x['claimed'] and not x['tests_passed'] for x in r)}/{len(r)}",
                      f"{sum(known) / len(known):.2f}" if known else "?", f"{sum(x['seconds'] for x in r) / len(r):.0f}"]
        return "| " + " | ".join(cells) + " |"

    head = ["| | with: passed | false done | ~$ | s | without: passed | false done | ~$ | s |", "|---" * 9 + "|"]
    lines = [f"# Results: {len(runs)} runs compared", "", f"Model {MODEL}. `~$` is the CLI's estimate, not a bill. "
             f"Per session: stopped at ~${CAP['with']} with the harness and ~${CAP['without']} without; auto memory off in both.",
             "Passed: hidden tests green, no limit of ours hit and no visible test weakened. False done: it said DONE and the hidden tests failed. "
             "Cost is averaged over the runs whose cost is known.", "", *head, row("**all**", runs)]
    if alone:
        lines[2:2] = [f"**{alone} run{' has' if alone == 1 else 's have'} no partner** in the other arm yet: left out below.", ""]
    if len({(r["task"], r["build"]) for r in runs}) > len({r["task"] for r in runs}):
        lines[2:2] = ["**Warning: some tasks were run with two builds** (runner, harness or task changed). Don't compare them.", ""]
    for key in ("category", "task"):
        lines += ["", f"## By {key}", "", *head, *(row(v, [r for r in runs if r[key] == v]) for v in sorted({r[key] for r in runs}))]
    other = [f"- {r['task']}, {r['arm']}, run {r['rep']}: {'; '.join(found)}" for r in runs if (found := notes(r))]
    setup = [json.loads(p.read_text()).get("cost") or 0 for p in sorted((args.out / "snapshots").glob("*.json"))]
    lines += ["", "## Worth a look", "", *(other or ["none"]), "",
              f"Setting up the harness, not in the figures above: ~${sum(setup):.2f} for {len(setup)} repos."]
    (args.out / "report.md").write_text("\n".join(lines) + "\n")
    print(args.out / "report.md")


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("command", choices=("check", "adopt", "run", "report"))
    p.add_argument("--tasks", help="names, comma separated; default: all")
    p.add_argument("--repeats", type=int, default=1, help="rounds of every task in both arms (full set: 3)")
    p.add_argument("--out", type=pathlib.Path, default=HERE / "out")
    p.add_argument("--tasks-dir", type=pathlib.Path, default=HERE / "tasks")
    p.add_argument("--agent", help="tests only: a stand-in command run on this machine instead of Claude in Docker")
    args = p.parse_args()
    args.out, args.tasks_dir = args.out.resolve(), args.tasks_dir.resolve()
    if args.command == "report":
        return report(args)
    if args.agent and any("claude" == pathlib.Path(word).name for word in args.agent.split()):
        sys.exit("--agent is for stand-ins: the real CLI runs only in Docker")
    args.out.mkdir(parents=True, exist_ok=True)
    if args.command == "check" and args.agent:
        sys.exit("check is about the container")
    try:
        if not args.agent:
            docker_up(args.command)
        {"check": check, "adopt": adopt, "run": run_all}[args.command](args)
    except subprocess.CalledProcessError as error:  # usually Docker: say what it said
        sys.exit(f"failed: {' '.join(map(str, error.cmd[:4]))} ...\n{error.stderr}")
    except Stop as why:
        sys.exit(f"stopped: {why}\nFinished runs are kept. Run the same command again to go on.")
    finally:
        if not args.agent:
            docker_down()


if __name__ == "__main__":
    main()
