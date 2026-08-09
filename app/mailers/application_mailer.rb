class ApplicationMailer < ActionMailer::Base
  default from: ENV.fetch("MAILER_FROM", "wedclub <no-reply@mail.wedclub.ph>")
  layout "mailer"
end
