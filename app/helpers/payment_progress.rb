module PaymentProgress
  def progress_indicator_class(status)
    case status
    when :paid     then "[&>*>*]:bg-green-600"
    when :overpaid then "[&>*>*]:bg-violet-500"
    when :partial  then "[&>*>*]:bg-amber-500"
    else                "[&>*>*]:bg-sky-500"
    end
  end

  def paid_amount_class(value)
    value.positive? ? "text-green-600" : "text-muted-foreground"
  end

  def unpaid_amount_class(value)
    return "text-amber-600" if value.negative?
    value.positive? ? "text-destructive" : "text-muted-foreground"
  end

  def progress_text_class(status)
    case status
    when :paid     then "text-green-600"
    when :overpaid then "text-violet-600"
    when :partial  then "text-amber-600"
    else                "text-sky-600"
    end
  end
end
