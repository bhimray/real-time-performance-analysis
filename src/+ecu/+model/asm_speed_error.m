function speedError = asm_speed_error(vx, vy, theta, referenceSpeed)
%#codegen
%ASM_SPEED_ERROR A3 ASM measurement definition, in m/s, for scalar or array inputs.
% theta is vehicle heading relative to the road, in radians. No curvature factor.
speedError = vx.*cos(theta)-vy.*sin(theta)-referenceSpeed;
end
