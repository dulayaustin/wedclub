class ApplicationMailer < ActionMailer::Base
  default from: ENV.fetch("MAILER_FROM", "Wedclub <no-reply@mail.wedclub.ph>")
  layout "mailer"
end
