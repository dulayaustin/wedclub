module ContactInquiries
  class Create
    Result = Data.define(:success, :contact_inquiry) do
      def success? = success
    end

    def initialize(params:)
      @params = params
    end

    def call
      contact_inquiry = ContactInquiry.new(@params)
      return Result.new(success: true, contact_inquiry: contact_inquiry) if contact_inquiry.spam?
      return Result.new(success: false, contact_inquiry: contact_inquiry) unless contact_inquiry.save

      ContactInquiryMailer.with(contact_inquiry: contact_inquiry).received.deliver_later
      Result.new(success: true, contact_inquiry: contact_inquiry)
    end
  end
end
