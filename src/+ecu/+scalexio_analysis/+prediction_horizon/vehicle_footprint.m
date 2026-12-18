function vertices=vehicle_footprint(reference,heading,lengthWidth,centerOffset)
% Planar box corners about an object origin; offset rotates with the body.
% reference = [station offset], heading is relative to the road tangent.
local=[-.5 -.5;.5 -.5;.5 .5;-.5 .5].*lengthWidth+centerOffset;
rotation=[cos(heading) -sin(heading);sin(heading) cos(heading)];
vertices=local*rotation.'+reference;
end
