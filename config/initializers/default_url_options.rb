Rails.application.routes.default_url_options[:host] = ENV.fetch('APP_HOST') do
  Rails.env.production? ? 'localhost:3000' : 'mtv.localhost:4000'
end
