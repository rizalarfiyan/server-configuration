ARG TTYD_IMAGE=tsl0922/ttyd:1.7.7-alpine@sha256:e17d5420fa78ea6271e32a06eec334adda6f54077e56e3969340fb47e604c24c
FROM ${TTYD_IMAGE} AS assets

RUN apk add --no-cache python3 curl
WORKDIR /build
RUN curl --fail --show-error --silent --location --retry 3 \
      https://raw.githubusercontent.com/ryanoasis/nerd-fonts/fa7b859994228a9c8759f99c55a8d31ee92a1b5e/patched-fonts/NerdFontsSymbolsOnly/SymbolsNerdFontMono-Regular.ttf \
      --output symbols.ttf \
    && echo 'f0f624d9b474bea1662cf7e862d44aebe1ae1f6c7f9cb7a0ca5d0e5ac9561c60  symbols.ttf' | sha256sum -c - \
    && curl --fail --show-error --silent --location --retry 3 \
      https://raw.githubusercontent.com/ryanoasis/nerd-fonts/fa7b859994228a9c8759f99c55a8d31ee92a1b5e/patched-fonts/NerdFontsSymbolsOnly/LICENSE \
      --output FONT-LICENSE
COPY scripts/build-index.py ./build-index.py
RUN python3 build-index.py

FROM ${TTYD_IMAGE}

USER root

RUN apk add --no-cache openssh-client

COPY --from=assets /build/index.html /usr/share/ttyd/index.html
COPY --from=assets /build/FONT-LICENSE /usr/share/licenses/nerd-fonts/LICENSE

ENTRYPOINT ["/sbin/tini", "--", "ttyd"]
