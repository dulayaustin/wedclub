class FinancialReportsController < ApplicationController
  ALL_STATUSES  = "all"
  DEFAULT_STATUS = "booked"
  STATUS_FILTERS = [ ALL_STATUSES, *Events::FinancialReport::STATUSES ].freeze

  before_action :require_account
  before_action :require_event

  def show
    render Views::FinancialReports::Show.new(
      report: Events::FinancialReport.new(event: current_event, status: status_filter).call,
      status_filter: status_filter
    )
  end

  private

  def status_filter
    @status_filter ||= STATUS_FILTERS.include?(params[:status]) ? params[:status] : DEFAULT_STATUS
  end
end
