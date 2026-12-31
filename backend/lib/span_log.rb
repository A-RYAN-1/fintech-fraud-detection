# Writes each finished span as one line of the JSON log, so a trace can be read in the host's log without a tracing
# account: filter by trace_id. request_id is on the line too, like on every other line of the request.
class SpanLog
  def export(spans, timeout: nil)
    spans.each { |span| Rails.logger.info(line(span)) }
    OpenTelemetry::SDK::Trace::Export::SUCCESS
  end

  def force_flush(timeout: nil) = OpenTelemetry::SDK::Trace::Export::SUCCESS

  def shutdown(timeout: nil) = OpenTelemetry::SDK::Trace::Export::SUCCESS

  private

  def line(span)
    {
      event: "span",
      name: span.name,
      trace_id: span.hex_trace_id,
      span_id: span.hex_span_id,
      parent_span_id: (span.hex_parent_span_id unless span.parent_span_id == OpenTelemetry::Trace::INVALID_SPAN_ID),
      duration_ms: ((span.end_timestamp - span.start_timestamp) / 1_000_000.0).round(1),
      error: (span.status.description if span.status.code == OpenTelemetry::Trace::Status::ERROR),
      **span.attributes.to_h.transform_keys(&:to_sym)
    }.compact
  end
end
