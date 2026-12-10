# syntax=docker/dockerfile:1

FROM python:3.12-slim@sha256:aa943ce411423c7582288f18707ff66eddcbaeb510502d747a72aeb34f30d159

# For the optional local Neon runs: run-neon.sh runs the model in opencode, which searches files
# with ripgrep and can't download it offline. Harbor installs opencode at the start of each run,
# using curl, nodejs and npm. Installing them here saves each run several minutes of downloads,
# which can make runs time out. On the portal, the models run in Codex and Antigravity CLI.
RUN apt-get update \
    && apt-get install -y --no-install-recommends ripgrep curl nodejs npm \
    && rm -rf /var/lib/apt/lists/*

# Pin all Python packages to exact versions for reproducibility.
RUN pip install --no-cache-dir \
    numpy==2.2.4 \
    pandas==2.2.3 \
    scikit-learn==1.6.1

RUN useradd --create-home agent \
    && mkdir -p /logs/artifacts /home/agent/data \
    && chown agent:agent /logs/artifacts

# Copy only agent-visible input files (never held-out labels or tests). Files with no public
# download link, like these, are copied by name.
COPY --chmod=a=rX train.csv test_features.csv /home/agent/data/

# Puts each file in environment/data/ into /home/agent/data/ with our own script, beside this
# file. environment/data/ is only for files with a public download link. This example has none,
# so the line puts nothing in. It needs Python 3.11 or later. Keep the line exactly as it is.
RUN --mount=type=bind,target=/context python3 /context/fetch_datasets.py /context /home/agent/data

WORKDIR /home/agent
