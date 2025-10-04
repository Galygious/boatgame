# Godot Water Simulation System

This project implements a realistic 2D water simulation system in Godot 4.x using GDScript.

## Files

- `WaterGrid.gd` - Main water simulation script
- `WaterSimulation.tscn` - Demo scene showing the water grid

## Features

### Water Grid
- **Resolution**: 64x64 grid of water height points
- **Height Range**: 0.0 to 1.0 (0.5 initial height)
- **Land Mass**: Circular island (radius 10 cells) centered in the grid
- **Action Strength**: Influences wave intensity based on distance from land

### Simulation Rules
- **Update Rate**: 5 updates per second (decoupled from rendering)
- **Direction Logic**: Each cell randomly flips between going up/down based on current height
- **Height Changes**: Influenced by self-direction and neighboring cells
- **Toroidal Edges**: Grid wraps around (opposite edges are neighbors)

### Rendering
- **Frame Rate**: 60 FPS with smooth interpolation
- **Visual**: Blue mesh grid with height-based vertex displacement
- **Smoothing**: Lerp interpolation between simulation updates

## Technical Implementation

### Grid Structure
Each grid cell contains:
```gdscript
{
    "height": float,        # 0.0 to 1.0
    "going_up": boolean,    # Random initial direction
    "action_strength": float # 0.0 (near land) to 1.0 (far water)
}
```

### Update Algorithm
1. Check if cell should flip direction based on height
2. Calculate self-influence (±HEIGHT_STEP)
3. Calculate neighbor influence (4-directional average)
4. Combine influences with equal weighting
5. Apply action strength and clamp height

### Rendering
- Mesh vertices updated each frame with interpolated heights
- Smooth transitions between simulation states
- World coordinates centered on grid origin

## Usage

### Basic Setup
1. Attach `WaterGrid.gd` to a Node3D
2. The script handles initialization and updates automatically
3. View the water simulation in the demo scene

### Boat Integration Points
The system provides utility functions for boat physics:

```gdscript
# Get water height at world position
var height = water_grid.get_height_at_world_position(boat_position)

# Get water normal (placeholder - for future gradient calculation)
var normal = water_grid.get_water_normal_at_position(boat_position)
```

## Customization

### Constants (defined in WaterGrid.gd)
- `GRID_SIZE = 64` - Grid resolution
- `LAND_RADIUS = 10` - Island size
- `HEIGHT_STEP = 0.02` - Wave amplitude
- `UPDATES_PER_SECOND = 5` - Simulation frequency

### Visual Customization
- Modify material properties in `setup_rendering()`
- Adjust mesh generation in `update_mesh()`
- Change colors, lighting, or add textures

## Performance Notes

- Simulation runs independently of rendering
- Toroidal neighbor calculation for seamless edges
- Efficient array-based grid storage
- Mesh regeneration only when needed

## Future Enhancements

1. **Boat Physics**: Use `get_height_at_world_position()` for boat pitch/roll
2. **Bilinear Interpolation**: Enhance height sampling between grid points
3. **Wave Physics**: Add proper water wave equations
4. **Shader Rendering**: Move to vertex/fragment shaders for better performance
5. **Multiple Water Types**: Different materials for deep/shallow water

## Running the Demo

1. Open `WaterSimulation.tscn` in Godot
2. Press Play (F5)
3. Observe the animated water surface
4. The land mass appears as a flat area in the center
5. Waves propagate from the water edges toward the center