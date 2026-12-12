# API key for the resend gem, which production uses as its Action Mailer delivery
# method (config/environments/production.rb). It's resend.api_key in the production
# credentials (edit with `just credentials-production-edit`). It's nil in development
# and test, which deliver through Mailpit and :test; in production a missing key
# fails each send with Resend::Error.
Resend.api_key = Rails.application.credentials.dig(:resend, :api_key)
