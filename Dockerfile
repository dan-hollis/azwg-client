# Build amneziawg-go (userspace fallback)
FROM golang:1.24-alpine AS builder

ARG AMNEZIAWG_GO_TAG=v0.2.9

RUN apk --no-cache add git
RUN git clone --branch "$AMNEZIAWG_GO_TAG" --depth 1 https://github.com/amnezia-vpn/amneziawg-go.git /amneziawg-go \
    && cd /amneziawg-go \
    && go mod download \
    && CGO_ENABLED=0 go build -ldflags '-s -w' -v -o amneziawg-go

# Final image
FROM alpine:3.21

ARG AMNEZIAWG_TOOLS_TAG=v1.0.20260223

RUN apk --no-cache add \
    iproute2 \
    iptables \
    bash \
    openresolv \
    tzdata

RUN apk --no-cache add --virtual .build-deps \
        build-base \
        git \
        linux-headers \
    && git clone --branch "$AMNEZIAWG_TOOLS_TAG" --depth 1 https://github.com/amnezia-vpn/amneziawg-tools.git /amneziawg-tools \
    && cd /amneziawg-tools/src \
    && make \
    && make install \
    && cd / \
    && rm -rf /amneziawg-tools \
    && apk del .build-deps \
    && sed -i 's|\[\[ $proto == -4 \]\] && cmd sysctl -q net\.ipv4\.conf\.all\.src_valid_mark=1|[[ $proto == -4 ]] \&\& [[ $(sysctl -n net.ipv4.conf.all.src_valid_mark) != 1 ]] \&\& cmd sysctl -q net.ipv4.conf.all.src_valid_mark=1|' /usr/bin/awg-quick

COPY --from=builder /amneziawg-go/amneziawg-go /usr/bin/
COPY --chmod=755 entrypoint.sh /

ENTRYPOINT ["/entrypoint.sh"]
