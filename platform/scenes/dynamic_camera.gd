class_name DynamicCamera extends Camera2D

const ZOOM_RATE : float = 1.0	# 2 seconds



func _on_camera_focus_area_entered(area: Area2D) -> void:
	# make sure area is a camera zone
	if area is CameraZone:
		
		if area.trap_top:
			limit_top = area.zone_top
		
		if area.trap_left:
			limit_left = area.zone_left
		
		if area.trap_bottom:
			limit_bottom = area.zone_bottom
		
		if area.trap_right:
			limit_right = area.zone_right


		var new_zoom = Vector2(area.zoom_scale, area.zoom_scale)
		var thisTween = get_tree().create_tween()
		thisTween.tween_property(self, "zoom", new_zoom, ZOOM_RATE)
