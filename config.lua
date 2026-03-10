Config = Config or {}

Config.Side = "right"
Config.MaxJobs = 3
Config.MaxGrade = 10

Config.IgnoredJobs = {
    ["unemployed"] = true,
}

Config.DenyDuty = {
    ["police"] = true,
    ["ambulance"] = true,
    ["judge"] = true,
}

Config.WhitelistJobs = {
    ["police"] = true,
    ["ambulance"] = true,
    ["mechanic"] = true,
    ["trucker"] = true,
    ["judge"] = true,
}

Config.Descriptions = {
    ["police"] = "Serve and protect the citizens of Los Santos",
    ["ambulance"] = "Provide emergency medical care and rescue operations",
    ["mechanic"] = "Vehicle repairs, modifications, and towing services",
    ["trucker"] = "Deliver packages and freight across San Andreas",
    ["judge"] = "Oversee court proceedings and legal matters",
}

Config.FontAwesomeIcons = {
    ["police"] = "fa-solid fa-handcuffs",
    ["ambulance"] = "fa-solid fa-user-doctor",
    ["mechanic"] = "fa-solid fa-wrench",
    ["trucker"] = "fa-solid fa-truck-front",
    ["judge"] = "fa-solid fa-gavel",
}
