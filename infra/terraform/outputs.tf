output "public_ip" {
  description = "Stable Elastic IP address of the HomeDine server."
  value       = aws_eip.homedine.public_ip
}

output "frontend_url" {
  description = "URL of the HomeDine frontend demo."
  value       = "http://${aws_eip.homedine.public_ip}:4173"
}

output "api_health_url" {
  description = "URL of the HomeDine API health endpoint."
  value       = "http://${aws_eip.homedine.public_ip}:5000/api/health"
}

output "nagios_url" {
  description = "URL of the Nagios monitoring interface."
  value       = "http://${aws_eip.homedine.public_ip}/nagios4"
}
