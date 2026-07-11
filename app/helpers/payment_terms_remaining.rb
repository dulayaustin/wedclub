module PaymentTermsRemaining
  # Shared explanation shown in the info tooltip beside every "Remaining" figure.
  def remaining_explanation
    "'Remaining value' compares the Actual Cost against the Payment Terms Total " \
      "added here. It does not reflect actual payments recorded."
  end

  # Color for a "remaining" figure: red when over-allocated (negative), amber
  # when there's still budget left to allocate (positive), green when exactly met.
  def remaining_color_class(value)
    if value.negative?
      "text-red-600"
    elsif value.positive?
      "text-amber-600"
    else
      "text-green-600"
    end
  end

  # Info tooltip explaining the "Remaining" figure. Shared by the payment terms
  # list and the payment term modal form.
  def remaining_info_tooltip
    Tooltip do
      TooltipTrigger do
        span(class: "cursor-help text-muted-foreground hover:text-foreground") do
          heroicon "information-circle", variant: :outline, options: { class: "size-4" }
        end
      end
      TooltipContent(class: "max-w-xs whitespace-normal") do
        remaining_explanation
      end
    end
  end
end
