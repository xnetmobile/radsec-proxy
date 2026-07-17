# syntax=docker/dockerfile:1.7

# ---------------------------------------------------------------------
# XNET RadSecProxy — hardened container image
# ---------------------------------------------------------------------

FROM alpine:3.20

ARG RADSECPROXY_UID=10001
ARG RADSECPROXY_GID=10001

# Pre-create the radsecproxy user/group with a fixed UID/GID *before*
# installing the package — apk's post-install hook detects the existing
# entries and reuses them instead of allocating its own.
RUN addgroup -S -g "${RADSECPROXY_GID}" radsecproxy \
 && adduser  -S -D -H -s /sbin/nologin \
             -G radsecproxy \
             -u "${RADSECPROXY_UID}" \
             radsecproxy \
 && apk add --no-cache \
        radsecproxy \
        tini \
        ca-certificates \
 && rm -f /etc/radsecproxy.conf

EXPOSE 1812/udp 1813/udp

USER ${RADSECPROXY_UID}:${RADSECPROXY_GID}

ENTRYPOINT ["/sbin/tini", "--"]
CMD ["radsecproxy", "-f", "-c", "/etc/radsecproxy.conf"]
