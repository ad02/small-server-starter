# Checks the plan with a pretend AWS, so it needs no account and costs nothing.
mock_provider "aws" {
  mock_data "aws_availability_zones" { defaults = { names = ["zone-a", "zone-b"] } }
  mock_data "aws_caller_identity" { defaults = { account_id = "123456789012" } }
  mock_data "aws_ssm_parameter" { defaults = { insecure_value = "ami-0123456789abcdef0" } }
  mock_resource "aws_iam_role" { defaults = { arn = "arn:aws:iam::123456789012:role/pretend" } }
}

variables {
  site_address = "shop.example.com"
  repo         = "https://github.com/example/small-server-starter"
  commit       = "0123456789abcdef0123456789abcdef01234567"
  budget_email = "owner@example.com"
}

run "only_web_traffic_gets_in" {
  assert {
    condition     = toset([for r in aws_vpc_security_group_ingress_rule.web : r.from_port]) == toset([80, 443])
    error_message = "Only ports 80 and 443 may be open."
  }
  assert {
    condition     = toset([for r in aws_vpc_security_group_egress_rule.out : r.from_port]) == toset([80, 443])
    error_message = "The server may only call out on web ports."
  }
}

run "the_server_is_locked_down" {
  assert {
    condition     = aws_instance.server.metadata_options[0].http_tokens == "required"
    error_message = "The server's keys must need a token."
  }
  assert {
    condition     = aws_instance.server.root_block_device[0].encrypted
    error_message = "The disk must be encrypted."
  }
}

run "the_password_stays_out_of_the_state" {
  assert {
    condition     = aws_ssm_parameter.grafana.type == "SecureString"
    error_message = "The password must be stored encrypted."
  }
  assert {
    condition     = strcontains(aws_instance.server.user_data, "GRAFANA_PASSWORD=$(/snap/bin/aws ssm get-parameter")
    error_message = "The first-start script must fetch the password, not contain it."
  }
}

run "the_server_reads_only_its_own_secrets" {
  assert {
    condition     = jsondecode(aws_iam_role_policy.own_secret.policy).Statement[0].Resource == "arn:aws:ssm:ap-southeast-1:123456789012:parameter/starter/*"
    error_message = "The server may read only the parameters under its own name."
  }
}

run "the_disk_is_in_the_backup_plan" {
  assert {
    condition     = aws_dlm_lifecycle_policy.daily.policy_details[0].target_tags.Backup == aws_instance.server.root_block_device[0].tags.Backup
    error_message = "The backup plan must pick this disk."
  }
}

run "a_branch_name_is_refused" {
  command = plan
  variables { commit = "main" }
  expect_failures = [var.commit]
}

run "a_full_web_address_is_refused" {
  command = plan
  variables { site_address = "https://shop.example.com/" }
  expect_failures = [var.site_address]
}
