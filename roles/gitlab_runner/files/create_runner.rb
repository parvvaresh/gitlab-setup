user = User.find_by_username("root") || User.admins.first
params = {
  runner_type: "instance_type",
  description: ENV["R_NAME"],
  tag_list: ENV["R_TAGS"].to_s.split(",").map(&:strip).reject(&:empty?),
  run_untagged: ENV["R_UNTAGGED"] == "true"
}
result = Ci::Runners::CreateRunnerService.new(user: user, params: params).execute
abort("CreateRunnerService failed: #{result.message}") unless result.success?
puts "RUNNER_TOKEN=#{result.payload[:runner].token}"
