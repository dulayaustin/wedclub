class UserMailer < ApplicationMailer
  def account_deleted
    @first_name = params[:first_name]

    mail(to: params[:email], subject: "Your #{Wedclub::APP_NAME} account has been deleted")
  end
end
