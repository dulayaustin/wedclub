class ApplicationMailer < ActionMailer::Base
  default from: ENV.fetch("MAILER_FROM", "#{Wedclub::APP_NAME} <no-reply@mail.wedclub.ph>")
  layout "mailer"
end
