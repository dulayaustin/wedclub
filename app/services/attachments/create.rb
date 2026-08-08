module Attachments
  class Create
    Result = Data.define(:success, :payable) do
      def success? = success
    end

    def initialize(payable:, attachment_name:, files:)
      @payable         = payable
      @attachment_name = attachment_name
      @files           = files.to_a.reject(&:blank?)
    end

    def call
      return Result.new(success: false, payable: @payable) if @files.empty?

      attachments.attach(@files)
      @payable.save(validate: false)
      attachments.reset

      Result.new(success: true, payable: @payable)
    end

    private

    def attachments
      @payable.public_send(@attachment_name)
    end
  end
end
