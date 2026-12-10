output "state_bucket_name" {
  description = "Name of the remote state bucket. Use it in envs/*/backend.tf."
  value       = aws_s3_bucket.state.bucket
}
