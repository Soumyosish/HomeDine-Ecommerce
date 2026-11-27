output "public_ip" {
  description = "Public IPv4 address of the HomeDine server."
  value       = aws_instance.homedine.public_ip
}

output "frontend_url" {
  description = "URL of the HomeDine frontend demo."
  value       = "http://${aws_instance.homedine.public_ip}:4173"
}

output "nagios_url" {
  description = "URL of the Nagios monitoring interface."
  value       = "http://${aws_instance.homedine.public_ip}/nagios4"
}
