FROM barichello/godot-ci:4.8

RUN apt-get update \
    && apt-get install -y --no-install-recommends libfontconfig1 fonts-dejavu-core \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /project

ENTRYPOINT ["godot"]
