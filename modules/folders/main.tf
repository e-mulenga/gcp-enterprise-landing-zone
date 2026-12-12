resource "google_folder" "this" {
  for_each = var.folders

  display_name        = each.value
  parent              = var.parent
  deletion_protection = var.deletion_protection
}
