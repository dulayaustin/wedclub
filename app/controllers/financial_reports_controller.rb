class FinancialReportsController < ApplicationController
  before_action :require_account
  before_action :require_event

  def show
    render Views::FinancialReports::Show.new(
      report: Events::FinancialReport.new(event: current_event).call
    )
  end
end
