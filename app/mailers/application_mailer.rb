class ApplicationMailer < ActionMailer::Base
  default from: ENV.fetch("MAILER_FROM", "WedClub <no-reply@wedclub.ph>")
  layout "mailer"
end
