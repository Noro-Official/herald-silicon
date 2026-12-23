foreach c {fast typ slow} { puts "=== CORNER $c"
  puts "setup [sta::format_time [sta::worst_slack_cmd max] 3]  hold [sta::format_time [sta::worst_slack_cmd min] 3]" }
puts "=== WORST SETUP"; report_checks -path_delay max -format end; puts "=== WORST HOLD"; report_checks -path_delay min -format end
