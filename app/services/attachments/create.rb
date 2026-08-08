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
      # Uploading a file must not be blocked by validations unrelated to the
      # attachment — a prospective supplier/venue may still have no actual_cost,
      # which is required only after creation. Attached::Many#attach saves
      # internally, and that save rolls back on such a record, leaving the
      # pending change in memory. Persist it explicitly without validating.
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
