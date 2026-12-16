output "service_name" {
  value = google_cloud_run_v2_service.catalogue.name
}

output "url" {
  value = google_cloud_run_v2_service.catalogue.uri
}
