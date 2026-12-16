module "hub_network" {
  source = "../../modules/networking"

  project_id             = module.projects["nethub"].project_id
  network_name           = "mgmt-vpc"
  subnets                = var.hub_network.subnets
  nat_regions            = { for alias in var.hub_network.nat_regions : alias => local.regions[alias] }
  internal_ranges        = [var.hub_network.address_space]
  inbound_dns_forwarding = var.hub_network.inbound_dns_forwarding
  forwarding_zones       = var.hub_network.onprem_dns
  vpn                    = var.hub_network.vpn
  vpn_shared_secret      = var.vpn_shared_secret

  private_zones = {
    "hub-internal" = {
      domain = var.dns_domain
    }
  }

  depends_on = [module.organization]
}
