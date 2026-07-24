output "server_public_ip" {
  description = "Public IP of the K3s server node."
  value       = aws_instance.server.public_ip
}

output "server_private_ip" {
  description = "Private IP of the K3s server node (used by agents to join)."
  value       = aws_instance.server.private_ip
}

output "agent_public_ips" {
  description = "Public IPs of the K3s agent nodes."
  value       = aws_instance.agent[*].public_ip
}

output "join_token_ssm_path" {
  description = "SSM Parameter Store path holding the K3s join token (SecureString)."
  value       = aws_ssm_parameter.k3s_token.name
}

output "vpc_id" {
  description = "ID of the VPC created for the cluster."
  value       = aws_vpc.this.id
}

output "security_group_id" {
  description = "ID of the K3s security group."
  value       = aws_security_group.k3s.id
}
