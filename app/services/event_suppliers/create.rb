module EventSuppliers
  class Create
    Result = Data.define(:success, :event_supplier) do
      def success? = success
    end

    def initialize(event:, params:)
      @event  = event
      @params = params
    end

    def call
      event_supplier = @event.event_suppliers.new(@params)

      if event_supplier.save
        Result.new(success: true,  event_supplier: event_supplier)
      else
        Result.new(success: false, event_supplier: event_supplier)
      end
    end
  end
end
