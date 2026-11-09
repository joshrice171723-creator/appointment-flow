FROM node:22-slim AS frontend
WORKDIR /build
COPY appointment_app/package*.json ./
RUN npm ci
COPY appointment_app/app/frontend ./app/frontend
RUN npm run build

FROM ruby:3.4-slim
RUN apt-get update && apt-get install -y --no-install-recommends build-essential libpq-dev libyaml-dev pkg-config tzdata \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY appointment_app/Gemfile* ./
RUN bundle install
COPY appointment_app/ ./
COPY --from=frontend /build/public/application.js ./public/application.js
RUN useradd --create-home flow && mkdir -p tmp log && chown -R flow:flow /app
USER flow
EXPOSE 8174
CMD ["bundle", "exec", "puma", "-t", "1:5", "-b", "tcp://0.0.0.0:8174"]
