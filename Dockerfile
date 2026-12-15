# Builds and runs fsshell on Linux. The block driver (fsLow.o / fsLowM1.o)
# is a prebuilt Linux object, so this is the way to build on macOS or Windows.
#
#   docker build -t mfs .
#   docker run -it --rm -v "$PWD/volumes:/data" mfs
#
# The volume file lives in /data so it survives between runs.
FROM debian:bookworm-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends gcc make libc6-dev libreadline-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
COPY . .
RUN make clean && make

VOLUME /data
CMD ["./fsshell", "/data/SampleVolume", "10000000", "512"]
