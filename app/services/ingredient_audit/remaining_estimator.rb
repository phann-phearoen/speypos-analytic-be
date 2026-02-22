module IngredientAudit
  class RemainingEstimator
    def initialize(audit_session:)
      @audit_session = audit_session
    end

    def call
      initial_quantity - expected_consumption
    end

    private

    attr_reader :audit_session

    def initial_quantity
      BigDecimal(audit_session.initial_quantity.to_s)
    end

    def expected_consumption
      BigDecimal(audit_session.expected_consumption.to_s)
    end
  end
end
