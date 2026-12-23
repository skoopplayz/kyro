FROM node:20-bookworm

RUN apt-get update \
  && apt-get install -y --no-install-recommends curl ca-certificates git tor gnupg unzip \
  && rm -rf /var/lib/apt/lists/*

# Ubuntu/Debian system libraries for Playwright Chromium
RUN npx -y playwright-core@1.49.0 install-deps chromium

WORKDIR /app
COPY package.json ./
RUN npm install --omit=dev --no-audit --no-fund \
  && ./node_modules/.bin/playwright-core install chromium

COPY . .

RUN sed -i 's/127.0.0.1:3012/0.0.0.0:3012/; s#launcher.example.com#:80#' Caddyfile \
  && (test -s /etc/tor/torrc || cp torrc /etc/tor/torrc) \
  && cat torrc >> /etc/tor/torrc \
  && bash setup-mail.sh \
  && service tor restart || true

ENV OTTA_HOST=0.0.0.0 \
    OTTA_PORT=3012 \
    OTTA_MAIL_HOST=http://127.0.0.1:4400 \
    OTTA_QUALITY=7

EXPOSE 3012

CMD ["bash", "-lc", "service tor start || true; node server.js"]
