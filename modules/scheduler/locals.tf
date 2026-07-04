data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

locals {
  schedule_rds = var.schedule_rds
  schedule_ec2 = var.schedule_ec2

  rds_instance_arn = var.schedule_rds ? "arn:aws:rds:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:db:${var.db_instance_identifier}" : null
  ec2_instance_arn = var.schedule_ec2 ? "arn:aws:ec2:${data.aws_region.current.name}:${data.aws_caller_identity.current.account_id}:instance/${var.ec2_instance_id}" : null

  # Default schedule (timezone from var.timezone, typically Asia/Kolkata IST):
  #   Every day: start 06:00, stop 11:00
  default_start_schedules = {
    daily_morning = {
      expression  = "cron(0 6 * * ? *)"
      description = "Daily 06:00"
    }
  }

  default_stop_schedules = {
    daily_morning = {
      expression  = "cron(0 11 * * ? *)"
      description = "Daily 11:00"
    }
  }

  start_schedules = length(var.start_schedules) > 0 ? var.start_schedules : local.default_start_schedules
  stop_schedules  = length(var.stop_schedules) > 0 ? var.stop_schedules : local.default_stop_schedules
}
