FROM ruby:3.3

WORKDIR /app
ENV RAILS_ENV=development

# Install Node (for Rails assets CLI deps even in API mode) & build tools
RUN apt-get update && apt-get install -y --no-install-recommends nodejs build-essential && rm -rf /var/lib/apt/lists/*

COPY Gemfile Gemfile.lock* ./
RUN gem install bundler -N && bundle install

COPY . .

EXPOSE 3000
CMD ["bash","-lc","bundle exec rails db:migrate && bundle exec rails s -b 0.0.0.0 -p 3000"]
