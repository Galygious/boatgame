extends Node3D

# Constants
const GRID_SIZE = 64
const LAND_RADIUS = 10
const HEIGHT_STEP = 0.02
const MIN_HEIGHT = 0.0
const MAX_HEIGHT = 1.0
const UPDATES_PER_SECOND = 5
const RENDER_FPS = 60

# Grid data structures
var grid_data = []
var prev_grid_data = []
var current_heights = []

# Rendering
var mesh_instance: MeshInstance3D
var material: StandardMaterial3D

# Timing
var update_timer = 0.0
var render_timer = 0.0
var last_update_time = 0.0

func _ready():
    initialize_grid()
    setup_rendering()
    randomize_initial_state()

func _process(delta):
    update_timers(delta)
    if should_update():
        update_water_simulation()
    if should_render():
        update_rendering()

func initialize_grid():
    """Initialize the 64x64 grid with default values"""
    grid_data.clear()
    prev_grid_data.clear()
    current_heights.clear()

    for y in range(GRID_SIZE):
        var row = []
        var prev_row = []
        var height_row = []

        for x in range(GRID_SIZE):
            # Calculate distance from center for action_strength
            var center_x = GRID_SIZE / 2.0
            var center_y = GRID_SIZE / 2.0
            var distance = sqrt(pow(x - center_x, 2) + pow(y - center_y, 2))

            var cell = {
                "height": 0.5,  # Start at middle height
                "going_up": false,  # Will be randomized
                "action_strength": 0.0  # Will be calculated
            }

            # Action strength: 1.0 at farthest water points, 0.0 near land edge
            if distance <= LAND_RADIUS:
                cell.action_strength = 0.0  # Land area
            else:
                # Linear falloff from land edge to maximum distance
                var max_distance = sqrt(pow(GRID_SIZE / 2.0, 2) * 2)  # Corner distance
                cell.action_strength = min(1.0, (distance - LAND_RADIUS) / (max_distance - LAND_RADIUS))

            row.append(cell)
            prev_row.append(cell.duplicate())
            height_row.append(0.5)

        grid_data.append(row)
        prev_grid_data.append(prev_row)
        current_heights.append(height_row)

func setup_rendering():
    """Set up the MeshInstance3D for water rendering"""
    mesh_instance = MeshInstance3D.new()
    add_child(mesh_instance)

    # Create material
    material = StandardMaterial3D.new()
    material.albedo_color = Color.BLUE
    material.metallic = 0.0
    material.roughness = 0.2

    # Generate initial mesh
    update_mesh()

func randomize_initial_state():
    """Randomize the going_up state for each cell"""
    for y in range(GRID_SIZE):
        for x in range(GRID_SIZE):
            grid_data[y][x].going_up = randi() % 2 == 0

    # Store initial state for rendering interpolation
    update_prev_grid_data()

func update_timers(delta):
    """Update timing for simulation and rendering"""
    update_timer += delta
    render_timer += delta

func should_update():
    """Check if it's time for a simulation update"""
    return update_timer >= (1.0 / UPDATES_PER_SECOND)

func should_render():
    """Check if it's time for a render update"""
    return render_timer >= (1.0 / RENDER_FPS)

func update_water_simulation():
    """Update the water simulation"""
    update_timer = 0.0

    # Update prev_grid_data before modifying grid_data
    update_prev_grid_data()

    # Apply water rules to each cell
    for y in range(GRID_SIZE):
        for x in range(GRID_SIZE):
            update_cell(x, y)

    last_update_time = Time.get_time_dict_from_system()["second"]

func update_cell(x, y):
    """Update a single cell according to water rules"""
    var cell = grid_data[y][x]
    var old_height = cell.height

    # Determine if direction should flip
    var flip_chance = old_height if cell.going_up else (1.0 - old_height)

    if randf() < flip_chance:
        cell.going_up = not cell.going_up

    # Calculate self influence
    var self_influence = HEIGHT_STEP if cell.going_up else -HEIGHT_STEP

    # Calculate neighbor influence (4-directional with wrapping)
    var neighbor_sum = 0.0
    var neighbor_count = 0

    for dy in [-1, 0, 1]:
        for dx in [-1, 0, 1]:
            if dx == 0 and dy == 0:
                continue  # Skip self

            var nx = (x + dx + GRID_SIZE) % GRID_SIZE
            var ny = (y + dy + GRID_SIZE) % GRID_SIZE

            neighbor_sum += grid_data[ny][nx].height
            neighbor_count += 1

    var avg_neighbor_height = neighbor_sum / neighbor_count
    var neighbor_influence = avg_neighbor_height - old_height

    # Combine influences with equal weight
    var total_influence = (self_influence * 0.5) + (neighbor_influence * 0.5)

    # Apply action strength and update height
    var new_height = old_height + (total_influence * cell.action_strength)

    # Clamp height
    cell.height = clamp(new_height, MIN_HEIGHT, MAX_HEIGHT)

func update_prev_grid_data():
    """Store current grid state for interpolation"""
    for y in range(GRID_SIZE):
        for x in range(GRID_SIZE):
            prev_grid_data[y][x] = grid_data[y][x].duplicate()

func update_rendering():
    """Update rendering with smooth interpolation"""
    render_timer = 0.0

    # Calculate interpolation factor based on time since last update
    var time_since_update = update_timer / (1.0 / UPDATES_PER_SECOND)
    var lerp_factor = clamp(time_since_update, 0.0, 1.0)

    # Interpolate heights for smooth rendering
    for y in range(GRID_SIZE):
        for x in range(GRID_SIZE):
            var prev_height = prev_grid_data[y][x].height
            var current_height = grid_data[y][x].height
            current_heights[y][x] = lerp(prev_height, current_height, lerp_factor)

    # Update mesh with interpolated heights
    update_mesh()

func update_mesh():
    """Update the mesh vertices with current interpolated heights"""
    # Create surface tool for mesh generation
    var st = SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(material)

    # Generate vertices for grid
    var vertices = []
    var indices = []

    for y in range(GRID_SIZE):
        for x in range(GRID_SIZE):
            # Calculate world position (assuming 1 unit per grid cell)
            var world_x = x - GRID_SIZE / 2.0
            var world_z = y - GRID_SIZE / 2.0
            var height = current_heights[y][x]

            # Create quad vertices
            var v1 = Vector3(world_x, height, world_z)
            var v2 = Vector3(world_x + 1, height, world_z)
            var v3 = Vector3(world_x + 1, height, world_z + 1)
            var v4 = Vector3(world_x, height, world_z + 1)

            vertices.append_array([v1, v2, v3, v4])

            # Create indices for two triangles per quad
            var base_index = y * GRID_SIZE * 4 + x * 4
            indices.append_array([
                base_index, base_index + 1, base_index + 2,
                base_index, base_index + 2, base_index + 3
            ])

    # Set vertices and indices
    for i in range(vertices.size()):
        st.set_position(vertices[i])

    # Create normals (simple up-facing for now)
    for i in range(vertices.size()):
        st.set_normal(Vector3.UP)

    # Create UVs (simple mapping)
    for y in range(GRID_SIZE):
        for x in range(GRID_SIZE):
            var u = float(x) / GRID_SIZE
            var v = float(y) / GRID_SIZE
            st.set_uv(Vector2(u, v))

    # Commit to mesh
    var mesh = st.commit()
    mesh_instance.mesh = mesh

# Utility functions for boat calculations (documented for future use)
func get_height_at_world_position(world_pos: Vector3) -> float:
    """
    Get interpolated water height at a world position.
    For future boat calculations - converts world position to grid coordinates
    and interpolates between grid points.
    """
    var grid_x = world_pos.x + GRID_SIZE / 2.0
    var grid_z = world_pos.z + GRID_SIZE / 2.0

    # Clamp to grid bounds
    grid_x = clamp(grid_x, 0, GRID_SIZE - 1)
    grid_z = clamp(grid_z, 0, GRID_SIZE - 1)

    # For now, return nearest neighbor - could be enhanced with bilinear interpolation
    var x_idx = int(grid_x)
    var z_idx = int(grid_z)

    return current_heights[z_idx][x_idx]

func get_water_normal_at_position(world_pos: Vector3) -> Vector3:
    """
    Get water surface normal at a position for boat physics.
    This would calculate the gradient of the water surface.
    """
    # Placeholder - would calculate based on neighboring heights
    return Vector3.UP