# Build context is src: the gems belong to the image, the sources are mounted
FROM docker.io/library/ruby:4-slim
RUN apt-get update \
  && apt-get -y install --no-install-recommends build-essential libyaml-dev \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /app
# Gemfile.lock decides, never change it here
ENV BUNDLE_FROZEN=true
COPY Gemfile Gemfile.lock ./
RUN bundle install

CMD ["bundle", "exec", "puma", "--config", "puma_config.rb"]
