function [names,tips]=metrics()
% Order and identifiers are the frozen simulation.PlotAnalysis vocabulary.
rows={
'Separation','Compare 3D and horizontal norms, vertical magnitude and signed altitude in metres. Only the last can be negative.';
'Altitude','MSL metres against time. Check the trim break before interpreting height changes.';
'Speed','Compare true airspeed with horizontal groundspeed and signed climb in m/s; wind changes their relation.';
'Attitude','Selected roll, pitch and yaw in degrees. An angular wrap is not an instantaneous turn.';
'Speed comparison','Solid selected and dashed reference air and ground speed (m/s), common times only.';
'Attitude comparison','Compare Euler angles in degrees on the shared interval. Watch angular wrapping.';
'Roll comparison','Bank in degrees. Compare selected versus reference roll at the same times.';
'Pitch comparison','Nose attitude in degrees; pitch need not equal flight-path angle.';
'Yaw comparison','Heading in degrees, not ground track. Watch angular wrapping.';
'Along and cross','Signed along and across the reference path in metres. Undefined below 0.1 m/s horizontal speed.';
'Relative NED','Selected minus reference in north, east and down metres. Positive down means lower.';
'North component','Positive means north of reference, metres.';
'East component','Positive means east of reference, metres.';
'Down component','Positive means below reference, metres.';
'Horizontal separation','Plan distance in metres; ignores vertical change.';
'3D separation','Euclidean distance in metres. No directional information.';
'Along-track deviation','Signed displacement along the reference velocity (m), undefined at low speed.';
'Cross-track deviation','Signed lateral displacement in metres, undefined at low speed.';
'Signed altitude difference','Selected minus reference height (m); positive means higher.';
'Intervention magnification','Zoom near edits to inspect NED differences (m); markers are not measured effects.';
'Estimation error','Distance in metres from forward position to simulated truth. Truth interpolation is retrospective only.';
'Navigation modes','Step categories show aiding condition, not a continuous error scale.';
'Recovery','Seconds from scheduled fault end to confirmed operational recovery. Accepted updates do not prove position accuracy. No point means no confirmed delay, not zero.';
'Forecast versus flight','Solid lines are later simulated positions; dash-dot lines are predictions in metres from a forward estimate. Later measurements and smoothing are excluded. Truth is used only for scoring.';
'Forecast versus flight (North)','North component (m), independently scaled. Inspect growth after origin.';
'Forecast versus flight (East)','East component (m), independently scaled. Inspect growth after origin.';
'Forecast versus flight (Down)','Down component (m), positive downward. Not absolute altitude.';
'Forecast error','Distance between causal forecast and retrospective truth (m); one flight is not a calibration study.';
'Covariance','Position spread in metres: square root of the sum of North, East and Down variances. Compare linearized and unscented propagation with sampled spread if present. Not actual error or a guaranteed radius.';
'Monte Carlo','Compare pointwise paired simulation or forecast paths in metres. At most 50 example paths per component.';
'Monte Carlo (North)','North spread (m) over valid trials. Pointwise only.';
'Monte Carlo (East)','East spread (m) over valid trials. Pointwise only.';
'Monte Carlo (Down)','Down spread (m) over valid trials. Positive down.';
'Sensitivity','Unitless marginal input correlations with endpoint coordinates or effects. Not causal; constants are undefined.';
'Matched effects','Paired endpoint changes (m), not independent flights. Forecast pairs vary a hypothetical turn rate.';
'Convergence','Running mean endpoint effect (m) versus valid pairs. Stability does not prove model accuracy.'};
names=rows(:,1)';tips=rows(:,2)';
end
