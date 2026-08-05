# frozen_string_literal: true

class Views::FinancialReports::Show < Views::Base
  def initialize(report:)
    @report = report
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new(title: "Financial Report") do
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

  def render_empty_state
    Card do
      CardContent(class: "py-10 text-center space-y-3") do
        Text(size: "2", weight: "muted") { "No booked or prospective venues or suppliers yet." }
        div(class: "flex items-center justify-center gap-2") do
          Link(href: event_venues_path, variant: :outline, size: :sm) { "Add a venue" }
          Link(href: event_suppliers_path, variant: :outline, size: :sm) { "Add a supplier" }
        end
      end
    end
  end
end
