class FinancialReportsController < ApplicationController
  ALL_STATUSES   = Events::PayableStatusFilter::ALL_STATUSES
  DEFAULT_STATUS = Events::PayableStatusFilter::DEFAULT_STATUS
  STATUS_FILTERS = Events::PayableStatusFilter::STATUS_FILTERS

  before_action :require_account
  before_action :require_event
  before_action :require_full_access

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
