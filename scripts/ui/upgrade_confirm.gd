extends RefCounted
class_name UpgradeConfirm


static func icon_path(id: String) -> String:
	return str(FarmView.UPGRADE_ICONS.get(id, FarmView.UPGRADE_ICONS["extra_plot"]))