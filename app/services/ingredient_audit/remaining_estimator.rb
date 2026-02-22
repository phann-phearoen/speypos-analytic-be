module IngredientAudit
  class RemainingEstimator
    def initialize(audit_session:)
      @audit_session = audit_session
    end

    def call
      initial_quantity + manual_inflows - expected_consumption
    end

    private

    attr_reader :audit_session

    def initial_quantity
      BigDecimal(audit_session.initial_quantity.to_s)
    end

    def manual_inflows
      BigDecimal(audit_session.manual_inflows.to_s)
    end

    def expected_consumption
      BigDecimal(audit_session.expected_consumption.to_s)
    end
  end
end
