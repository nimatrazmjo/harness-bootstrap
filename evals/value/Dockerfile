FROM node:22-slim
RUN apt-get update -qq && apt-get install -y -qq git jq python3 >/dev/null && rm -rf /var/lib/apt/lists/*
# The mounted repo can show another owner than the agent's user, depending on the Docker setup
RUN git config --system --add safe.directory '*'
RUN npm install -g -s @anthropic-ai/claude-code@2.1.358
