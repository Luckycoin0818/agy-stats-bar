#!/usr/bin/env ruby
# frozen_string_literal: true

require 'json'
require 'time'
require 'date'

PRICING_RULES = [
  { pattern: /pro|ultra|opus/i, input: 1.25, cache_read: 0.3125, output: 10.00 },
  { pattern: /flash|lite|haiku/i, input: 0.10, cache_read: 0.025, output: 0.40 },
  { pattern: /neon|hydrogen|sonnet/i, input: 0.50, cache_read: 0.125, output: 2.00 }
].freeze
DEFAULT_PRICE = { input: 0.50, cache_read: 0.125, output: 2.00 }.freeze

def price_for(model)
  PRICING_RULES.find { |r| model.to_s.match?(r[:pattern]) } || DEFAULT_PRICE
end

now = Time.now
today_date = Date.today
cutoffs = {
  'today' => Time.new(now.year, now.month, now.day, 0, 0, 0, now.utc_offset),
  '7d'    => now - 7 * 86_400,
  '30d'   => now - 30 * 86_400,
  'all'   => Time.at(0)
}

stats = {}
cutoffs.each_key do |k|
  stats[k] = {
    requests: 0,
    input_tokens: 0,
    cache_read_tokens: 0,
    cache_write_tokens: 0,
    output_tokens: 0,
    cost: 0.0,
    hourly: Hash.new { |h, hr| h[hr] = { tokens: 0, requests: 0, cost: 0.0 } },
    daily: Hash.new { |h, d| h[d] = { tokens: 0, requests: 0, cost: 0.0 } }
  }
end

brain_dir = File.expand_path('~/.gemini/antigravity/brain')
files = Dir.glob(File.join(brain_dir, '*', '.system_generated', 'logs', 'transcript.jsonl'))

files.each do |file|
  File.foreach(file) do |line|
    next if line.strip.empty?

    begin
      obj = JSON.parse(line)
    rescue JSON::ParserError
      next
    end
    next unless obj['type'] == 'PLANNER_RESPONSE'

    ts = now
    if obj['created_at']
      begin
        ts = Time.iso8601(obj['created_at']).localtime
      rescue ArgumentError
        # ignore
      end
    end

    day_key = ts.strftime('%Y-%m-%d')
    model = (obj['model'] || 'unknown').to_s
    in_tok = (obj['input_tokens'] || 0).to_i
    cache_read = (obj['cache_read_tokens'] || 0).to_i
    cache_write = (obj['cache_write_tokens'] || 0).to_i
    out_tok = (obj['output_tokens'] || 0).to_i
    total_tok = in_tok + cache_read + cache_write + out_tok

    p = price_for(model)
    req_cost = (in_tok * p[:input] + cache_read * p[:cache_read] + out_tok * p[:output]) / 1_000_000.0

    cutoffs.each do |k, cutoff|
      next if ts < cutoff

      s = stats[k]
      s[:requests] += 1
      s[:input_tokens] += in_tok
      s[:cache_read_tokens] += cache_read
      s[:cache_write_tokens] += cache_write
      s[:output_tokens] += out_tok
      s[:cost] += req_cost

      d = s[:daily][day_key]
      d[:tokens] += total_tok
      d[:requests] += 1
      d[:cost] += req_cost

      hr = s[:hourly][ts.hour]
      hr[:tokens] += total_tok
      hr[:requests] += 1
      hr[:cost] += req_cost
    end
  end
end

output = {}
stats.each do |k, s|
  total_tok = s[:input_tokens] + s[:cache_read_tokens] + s[:cache_write_tokens] + s[:output_tokens]
  prompt_tok = s[:input_tokens] + s[:cache_read_tokens]
  hit_rate = prompt_tok.positive? ? (s[:cache_read_tokens].to_f / prompt_tok * 100.0) : 0.0

  trend = if k == 'today'
            (0..23).map do |h|
              item = s[:hourly][h]
              {
                date: format('%02d:00', h),
                label: format('%02d:00', h),
                tokens: item[:tokens],
                requests: item[:requests],
                cost: item[:cost].round(4)
              }
            end
          else
            days_list = case k
                        when '7d'
                          (0..6).map { |i| (today_date - (6 - i)).strftime('%Y-%m-%d') }
                        when '30d'
                          (0..29).map { |i| (today_date - (29 - i)).strftime('%Y-%m-%d') }
                        else
                          if s[:daily].empty?
                            (0..9).map { |i| (today_date - (9 - i)).strftime('%Y-%m-%d') }
                          else
                            min_d = Date.parse(s[:daily].keys.min)
                            span = [(today_date - min_d).to_i, 9].max
                            span = [span, 29].min
                            (0..span).map { |i| (today_date - (span - i)).strftime('%Y-%m-%d') }
                          end
                        end

            days_list.map do |d|
              item = s[:daily][d]
              {
                date: d,
                label: d[5..9].tr('-', '/'),
                tokens: item[:tokens],
                requests: item[:requests],
                cost: item[:cost].round(4)
              }
            end
          end

  output[k] = {
    cost: s[:cost].round(2),
    requests: s[:requests],
    total_tokens: total_tok,
    input_tokens: s[:input_tokens],
    output_tokens: s[:output_tokens],
    cache_read_tokens: s[:cache_read_tokens],
    cache_write_tokens: s[:cache_write_tokens],
    cache_hit_rate: hit_rate.round(1),
    trend: trend
  }
end

json_str = JSON.generate(output)
data_js_path = File.expand_path('~/.local/share/agy-stats-bar/data.js')
File.write(data_js_path, "window.USAGE_DATA = #{json_str};\n") if Dir.exist?(File.dirname(data_js_path))
puts json_str
