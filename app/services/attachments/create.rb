module Attachments
  class Create
    Result = Data.define(:success, :payable, :error) do
      def success? = success
    end

    def initialize(payable:, attachment_name:, files:)
      @payable         = payable
      @attachment_name = attachment_name
      @files           = files.to_a.reject(&:blank?)
    end

    def call
      return failure("Please choose a file to upload.") if @files.empty?
      return failure(limit_message) if over_limit?

      attachments.attach(@files)
      @payable.save(validate: false)
      attachments.reset

      Result.new(success: true, payable: @payable, error: nil)
    end

    private

    def attachments
      @payable.public_send(@attachment_name)
    end

    def failure(error)
      Result.new(success: false, payable: @payable, error: error)
    end

    def over_limit?
      @files.size > remaining_slots
    end

    def remaining_slots
      @remaining_slots ||= @payable.remaining_attachment_slots(@attachment_name)
    end

    def limit_message
      allowance = "You can upload up to #{Payable::MAX_ATTACHMENTS} files."
      return "#{allowance} Remove one before uploading another." if remaining_slots <= 0

      "#{allowance} You can add #{remaining_slots} more #{'file'.pluralize(remaining_slots)}."
    end
  end
end
