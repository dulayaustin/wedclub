# frozen_string_literal: true

class Views::FinancialReports::Show < Views::Base
  def initialize(report:, status_filter: FinancialReportsController::DEFAULT_STATUS)
    @report        = report
    @status_filter = status_filter
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new(
      title: "Financial Report",
      subtitle: "Track payments against actual costs and see what's still outstanding",
      actions: method(:render_filter)
    ) do
      div(class: "space-y-6") do
        render Views::FinancialReports::Summary.new(report: @report)

        if @report.any?
          @report.groups.each do |group|
            render Views::FinancialReports::Section.new(group: group, currency: @report.currency)
          end
        else
          render_empty_state
        end
      end
    end
  end

  private

  def filter_options
    [ [ FinancialReportsController::ALL_STATUSES, "All" ],
      *Events::FinancialReport::STATUSES.map { |status| [ status, status.humanize ] } ]
  end

  def render_filter
    DropdownMenu do
      DropdownMenuTrigger do
        Button(variant: :outline, class: "gap-1.5") do
          heroicon "funnel", variant: :outline, options: { class: "size-4" }
          plain active_label
          Badge(variant: :outline, size: :sm) { count_for(@status_filter).to_s }
          heroicon "chevron-down", variant: :outline, options: { class: "size-4 opacity-50" }
        end
      end
      DropdownMenuContent do
        filter_options.each do |value, label|
          DropdownMenuItem(href: filter_href(value), class: value == @status_filter ? "bg-accent" : nil) do
            span { label }
            span(class: "ml-auto text-xs tabular-nums text-muted-foreground") { count_for(value).to_s }
          end
        end
      end
    end
  end

  def active_label
    filter_options.to_h.fetch(@status_filter, "All")
  end

  def filter_href(value) = financial_report_path(status: value)

  def count_for(value) = @report.status_counts.fetch(value, 0)

  def render_empty_state
    Card do
      CardContent(class: "py-10 text-center space-y-3") do
        if count_for(FinancialReportsController::ALL_STATUSES).zero?
          Text(size: "2", weight: "muted") { "No booked or prospective venues or suppliers yet." }
          div(class: "flex items-center justify-center gap-2") do
            Link(href: event_venues_path, variant: :outline, size: :sm) { "Add a venue" }
            Link(href: event_suppliers_path, variant: :outline, size: :sm) { "Add a supplier" }
          end
        else
          Text(size: "2", weight: "muted") { "No venues or suppliers match this filter." }
          div(class: "flex items-center justify-center") do
            Link(href: filter_href(FinancialReportsController::ALL_STATUSES), variant: :outline, size: :sm) do
              "Show all"
            end
          end
        end
      end
    end
  end
end
