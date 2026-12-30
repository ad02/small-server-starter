output "address" {
  value       = aws_eip.server.public_ip
  description = "Point your domain here."
}

output "sign_in" {
  value       = "aws ssm start-session --region ${var.region} --target ${aws_instance.server.id}"
  description = "Opens a shell on the server. No SSH key needed."
}

output "open_grafana" {
  value       = "aws ssm start-session --region ${var.region} --target ${aws_instance.server.id} --document-name AWS-StartPortForwardingSession --parameters portNumber=3000,localPortNumber=3000"
  description = "Then open http://localhost:3000 on your own computer."
}
