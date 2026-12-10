function record = perturbRecord(original, lateralOffset, speedOffset)
%PERTURBRECORD Change only launch e/v_error, preserving frozen vx/P/other fields.
record = original;
record.X0(1) = original.X0(1) + lateralOffset;
record.X0(3) = original.X0(3) + speedOffset;
end
