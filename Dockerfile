FROM ubuntu:24.04

RUN apt-get update && apt-get install -y --no-install-recommends \
    git build-essential cmake ninja-build pkg-config \
    libwxgtk3.2-dev libwxgtk-webview3.2-dev \
    libgdal-dev libboost-all-dev libeigen3-dev \
    libcurl4-openssl-dev libgl1-mesa-dev libglu1-mesa-dev libwebkit2gtk-4.1-dev

WORKDIR /tmp/geoda

COPY . .

RUN cmake -S . -B build -G Ninja \
      -DCMAKE_BUILD_TYPE=Release \
      -DGEODA_USE_CLAPACK_EXTERNAL=ON \
      -DGEODA_PROJ_DATA_DIR=/usr/share/proj \
    && cmake --build build

CMD ["/tmp/geoda/build/bin/GeoDa"]
