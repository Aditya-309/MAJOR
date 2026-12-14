# dependency-graph

<!-- BEGIN GENERATED: dependency-graph -->
Total dependency edges: **480** (call / inherit / import).

## Highest fan-in (most referenced units)

| Referenced unit | Incoming refs |
|---|---|
| `+preprocessing/RunPreprocessingStressTests.m` | 407 |
| `+preprocessing/PreprocessingConfig.m` | 138 |
| `+preprocessing/RunPreprocessingTests.m` | 49 |
| `+preprocessing/PreprocessRun.m` | 47 |
| `+preprocessing/BuildAlignedSensorData.m` | 44 |
| `+preprocessing/ProjectPaths.m` | 41 |
| `+preprocessing/LoadSensorData.m` | 41 |
| `+preprocessing/SensorDataContracts.m` | 40 |
| `+resilience/RunExperiment.m` | 38 |
| `+preprocessing/ProcessSensorTimestamps.m` | 37 |
| `+preprocessing/BuildPreprocessingReport.m` | 30 |
| `+preprocessing/InspectRun.m` | 29 |
| `+preprocessing/ExportPreprocessedData.m` | 29 |
| `+resilience/ExperimentDiagnosticsView.m` | 26 |
| `+sensorsimulation/ValidateSensorSimulationInput.m` | 23 |
| `+preprocessing/ValidatePreprocessingConfig.m` | 23 |
| `+resilience/ValidateExperimentConfig.m` | 22 |
| `+resilience/ResilienceConfig.m` | 20 |
| `+resilience/ExperimentResultsView.m` | 19 |
| `+dynamics/AerodynamicMoments.m` | 18 |
| `+preprocessing/InspectSensorQuality.m` | 18 |
| `+preprocessing/GetPreprocessingReport.m` | 18 |
| `+estimation/BuildMeasurementTimeline.m` | 16 |
| `+resilience/RunResilienceTests.m` | 15 |
| `+estimation/StateDefinition.m` | 15 |
| `+noisemodels/ValidateSensorNoiseConfig.m` | 15 |
| `+preprocessing/DetectSensorOutliers.m` | 15 |
| `+resilience/LoadExperiment.m` | 15 |
| `+dynamics/AerodynamicForces.m` | 13 |
| `+estimation/ProjectPaths.m` | 13 |

## All dependency edges

| From | To | Type | Call sites |
|---|---|---|---|
| `+coordinates/ECEF2LLA.m` | `+coordinates/WGS84.m` | call | 1 |
| `+coordinates/LLA2ECEF.m` | `+coordinates/WGS84.m` | call | 1 |
| `+coordinates/PropagateQuaternion.m` | `+coordinates/NormalizeQuaternion.m` | call | 2 |
| `+coordinates/QuaternionDerivative.m` | `+coordinates/SkewSymmetric.m` | call | 1 |
| `+dynamics/AerodynamicForces.m` | `+config/AircraftConfig.m` | call | 3 |
| `+dynamics/AerodynamicForces.m` | `+dynamics/AerodynamicMoments.m` | call | 15 |
| `+dynamics/AerodynamicForces.m` | `+dynamics/PropulsionModel.m` | call | 2 |
| `+dynamics/AerodynamicForces.m` | `+resilience/RunResilienceTests.m` | call | 2 |
| `+dynamics/AerodynamicMoments.m` | `+config/AircraftConfig.m` | call | 4 |
| `+dynamics/AerodynamicMoments.m` | `+dynamics/AerodynamicForces.m` | call | 10 |
| `+dynamics/AerodynamicMoments.m` | `+dynamics/PropulsionModel.m` | call | 2 |
| `+dynamics/AerodynamicMoments.m` | `+resilience/RunResilienceTests.m` | call | 2 |
| `+dynamics/AircraftDynamics6DOF.m` | `+dynamics/StateDerivatives.m` | call | 1 |
| `+dynamics/ForcesAndMoments.m` | `+coordinates/DCM2Quaternion.m` | call | 1 |
| `+dynamics/ForcesAndMoments.m` | `+coordinates/Euler2DCM.m` | call | 1 |
| `+dynamics/ForcesAndMoments.m` | `+dynamics/AerodynamicForces.m` | call | 1 |
| `+dynamics/ForcesAndMoments.m` | `+dynamics/AerodynamicMoments.m` | call | 1 |
| `+dynamics/ForcesAndMoments.m` | `+dynamics/GravityModel.m` | call | 1 |
| `+dynamics/ForcesAndMoments.m` | `+dynamics/PropulsionModel.m` | call | 1 |
| `+dynamics/GravityModel.m` | `+coordinates/Euler2Quaternion.m` | call | 1 |
| `+dynamics/GravityModel.m` | `+coordinates/NormalizeQuaternion.m` | call | 1 |
| `+dynamics/GravityModel.m` | `+coordinates/Quaternion2DCM.m` | call | 1 |
| `+dynamics/PropulsionModel.m` | `+dynamics/AerodynamicForces.m` | call | 2 |
| `+dynamics/PropulsionModel.m` | `+dynamics/AerodynamicMoments.m` | call | 2 |
| `+dynamics/RotationalDynamics.m` | `+dynamics/ForcesAndMoments.m` | call | 1 |
| `+dynamics/StateDerivatives.m` | `+coordinates/Euler2DCM.m` | call | 1 |
| `+dynamics/StateDerivatives.m` | `+coordinates/Euler2Quaternion.m` | call | 1 |
| `+dynamics/StateDerivatives.m` | `+coordinates/NormalizeQuaternion.m` | call | 1 |
| `+dynamics/StateDerivatives.m` | `+coordinates/QuaternionDerivative.m` | call | 1 |
| `+dynamics/StateDerivatives.m` | `+dynamics/RotationalDynamics.m` | call | 1 |
| `+dynamics/StateDerivatives.m` | `+dynamics/TranslationalDynamics.m` | call | 1 |
| `+dynamics/TranslationalDynamics.m` | `+dynamics/ForcesAndMoments.m` | call | 1 |
| `+dynamics/TrimState.m` | `+config/AircraftConfig.m` | call | 1 |
| `+dynamics/TrimState.m` | `+coordinates/Euler2Quaternion.m` | call | 1 |
| `+dynamics/TrimState.m` | `+dynamics/AircraftDynamics6DOF.m` | call | 1 |
| `+estimation/AttitudeKinematics.m` | `+coordinates/Euler2DCM.m` | call | 1 |
| `+estimation/BuildDiagnostics.m` | `+estimation/BuildInvestigationEvents.m` | call | 1 |
| `+estimation/BuildDiagnostics.m` | `+estimation/CalculateConfidence.m` | call | 2 |
| `+estimation/BuildDiagnostics.m` | `+estimation/CalculateIntegrityIndex.m` | call | 2 |
| `+estimation/BuildDiagnostics.m` | `+estimation/CalculateSensorContribution.m` | call | 2 |
| `+estimation/BuildDiagnostics.m` | `+estimation/DetectModelMismatch.m` | call | 1 |
| `+estimation/BuildEstimationReport.m` | `+estimation/CalculateNISPerType.m` | call | 2 |
| `+estimation/BuildInvestigationEvents.m` | `+estimation/ChiSquareQuantile.m` | call | 1 |
| `+estimation/BuildMeasurementTimeline.m` | `+resilience/ExperimentDiagnosticsView.m` | call | 5 |
| `+estimation/BuildMeasurementTimeline.m` | `+resilience/RunResilienceTests.m` | call | 1 |
| `+estimation/BuildNoiseModels.m` | `+estimation/AttitudeKinematics.m` | call | 1 |
| `+estimation/BuildNoiseModels.m` | `+estimation/StateDefinition.m` | call | 1 |
| `+estimation/CalculateConfidence.m` | `+estimation/StateDefinition.m` | call | 1 |
| `+estimation/CalculateEstimationMetrics.m` | `+coordinates/Euler2Quaternion.m` | call | 1 |
| `+estimation/CalculateEstimationMetrics.m` | `+estimation/ChiSquareQuantile.m` | call | 1 |
| `+estimation/CalculateEstimationMetrics.m` | `+estimation/RunSmoothing.m` | call | 5 |
| `+estimation/CalculateEstimationMetrics.m` | `+estimation/StateDefinition.m` | call | 1 |
| `+estimation/CalculateIntegrityIndex.m` | `+estimation/ChiSquareQuantile.m` | call | 2 |
| `+estimation/CalculateNISPerType.m` | `+estimation/CalculateSensorContribution.m` | call | 2 |
| `+estimation/CalculateNISPerType.m` | `+estimation/ChiSquareQuantile.m` | call | 2 |
| `+estimation/CalculateNISPerType.m` | `ValidationLab/RunMonteCarlo.m` | call | 2 |
| `+estimation/CalculateSensorContribution.m` | `+estimation/CalculateNISPerType.m` | call | 2 |
| `+estimation/CalculateSensorContribution.m` | `+estimation/ChiSquareQuantile.m` | call | 1 |
| `+estimation/CalculateSensorContribution.m` | `ValidationLab/RunMonteCarlo.m` | call | 2 |
| `+estimation/ConsiderInitCrossCovariance.m` | `+estimation/InitializeState.m` | call | 1 |
| `+estimation/ConsiderPredict.m` | `+coordinates/Euler2DCM.m` | call | 1 |
| `+estimation/ConsiderPredict.m` | `+estimation/StateTransitionModel.m` | call | 1 |
| `+estimation/ConvertLLA2NED.m` | `+coordinates/WGS84.m` | call | 1 |
| `+estimation/ConvertLLA2NED.m` | `+estimation/ConvertNED2LLA.m` | call | 2 |
| `+estimation/ConvertNED2LLA.m` | `+coordinates/WGS84.m` | call | 1 |
| `+estimation/ConvertNED2LLA.m` | `+estimation/ConvertLLA2NED.m` | call | 3 |
| `+estimation/CreateEKF.m` | `+estimation/MeasurementJacobian.m` | call | 1 |
| `+estimation/CreateEKF.m` | `+estimation/MeasurementModel.m` | call | 1 |
| `+estimation/CreateEKF.m` | `+estimation/StateDefinition.m` | call | 1 |
| `+estimation/CreateEKF.m` | `+estimation/StateTransitionJacobian.m` | call | 2 |
| `+estimation/CreateEKF.m` | `+estimation/StateTransitionModel.m` | call | 1 |
| `+estimation/CreateUKF.m` | `+estimation/MeasurementModel.m` | call | 1 |
| `+estimation/CreateUKF.m` | `+estimation/StateDefinition.m` | call | 1 |
| `+estimation/CreateUKF.m` | `+estimation/StateTransitionModel.m` | call | 1 |
| `+estimation/DetectModelMismatch.m` | `+estimation/StateDefinition.m` | call | 1 |
| `+estimation/DiscoverRuns.m` | `+estimation/ProjectPaths.m` | call | 2 |
| `+estimation/DiscoverRuns.m` | `+preprocessing/DiscoverRuns.m` | call | 1 |
| `+estimation/EstimationConfig.m` | `+resilience/GetResilienceExport.m` | call | 1 |
| `+estimation/EvaluateAgainstGroundTruth.m` | `+coordinates/Euler2DCM.m` | call | 1 |
| `+estimation/EvaluateAgainstGroundTruth.m` | `+coordinates/Euler2Quaternion.m` | call | 1 |
| `+estimation/EvaluateAgainstGroundTruth.m` | `+estimation/CalculateEstimationMetrics.m` | call | 1 |
| `+estimation/EvaluateAgainstGroundTruth.m` | `+estimation/ConvertLLA2NED.m` | call | 1 |
| `+estimation/EvaluateAgainstGroundTruth.m` | `+estimation/SlerpQuaternions.m` | call | 1 |
| `+estimation/ExportEstimationResults.m` | `+estimation/StateDefinition.m` | call | 1 |
| `+estimation/GetEstimationReport.m` | `+estimation/ProjectPaths.m` | call | 1 |
| `+estimation/InitializeConsider.m` | `+estimation/ConsiderInitCrossCovariance.m` | call | 1 |
| `+estimation/InitializeState.m` | `+dynamics/GravityModel.m` | call | 1 |
| `+estimation/InitializeState.m` | `+estimation/ConvertLLA2NED.m` | call | 1 |
| `+estimation/InitializeState.m` | `+estimation/MagneticReferenceNED.m` | call | 1 |
| `+estimation/InitializeState.m` | `+estimation/StateDefinition.m` | call | 1 |
| `+estimation/InitializeState.m` | `+estimation/WrapAngle.m` | call | 1 |
| `+estimation/InspectRun.m` | `+estimation/BuildMeasurementTimeline.m` | call | 1 |
| `+estimation/InspectRun.m` | `+estimation/LoadPreprocessedRun.m` | call | 1 |
| `+estimation/InspectRun.m` | `+estimation/ProjectPaths.m` | call | 2 |
| `+estimation/InspectRun.m` | `+estimation/ValidatePreprocessedRun.m` | call | 1 |
| `+estimation/InspectRun.m` | `+preprocessing/InspectRun.m` | call | 1 |
| `+estimation/LoadPreprocessedRun.m` | `+estimation/ProjectPaths.m` | call | 2 |
| `+estimation/MeasurementJacobian.m` | `+estimation/AttitudeKinematics.m` | call | 1 |
| `+estimation/MeasurementJacobian.m` | `+estimation/ConvertNED2LLA.m` | call | 3 |
| `+estimation/MeasurementJacobian.m` | `+estimation/MagneticReferenceNED.m` | call | 3 |
| `+estimation/MeasurementJacobian.m` | `+estimation/StateDefinition.m` | call | 1 |
| `+estimation/MeasurementModel.m` | `+coordinates/Euler2DCM.m` | call | 1 |
| `+estimation/MeasurementModel.m` | `+estimation/ConvertNED2LLA.m` | call | 1 |
| `+estimation/MeasurementModel.m` | `+estimation/MagneticReferenceNED.m` | call | 1 |
| `+estimation/MeasurementModel.m` | `+estimation/StateDefinition.m` | call | 1 |
| `+estimation/ProjectPaths.m` | `+preprocessing/ProjectPaths.m` | call | 1 |
| `+estimation/RunFilter.m` | `+estimation/ChiSquareQuantile.m` | call | 1 |
| `+estimation/RunFilter.m` | `+estimation/ConsiderInitCrossCovariance.m` | call | 1 |
| `+estimation/RunFilter.m` | `+estimation/ConsiderMeasurementUpdate.m` | call | 1 |
| `+estimation/RunFilter.m` | `+estimation/ConsiderPostUpdate.m` | call | 1 |
| `+estimation/RunFilter.m` | `+estimation/ConsiderPredict.m` | call | 1 |
| `+estimation/RunFilter.m` | `+estimation/ConvertLLA2NED.m` | call | 1 |
| `+estimation/RunFilter.m` | `+estimation/ConvertNED2LLA.m` | call | 1 |
| `+estimation/RunFilter.m` | `+estimation/InitializeConsider.m` | call | 1 |
| `+estimation/RunFilter.m` | `+estimation/MagneticReferenceNED.m` | call | 1 |
| `+estimation/RunFilter.m` | `+estimation/MeasurementJacobian.m` | call | 3 |
| `+estimation/RunFilter.m` | `+estimation/MeasurementModel.m` | call | 4 |
| `+estimation/RunFilter.m` | `+estimation/MonitorUpdate.m` | call | 1 |
| `+estimation/RunFilter.m` | `+estimation/ProtectNullSpaceCovariance.m` | call | 2 |
| `+estimation/RunFilter.m` | `+estimation/ProtectVerticalConsiderCovariance.m` | call | 1 |
| `+estimation/RunFilter.m` | `+estimation/SensorHealthMonitor.m` | call | 1 |
| `+estimation/RunFilter.m` | `+estimation/StateDefinition.m` | call | 1 |
| `+estimation/RunFilter.m` | `+estimation/StateTransitionJacobian.m` | call | 1 |
| `+estimation/RunSmoothing.m` | `+estimation/CalculateEstimationMetrics.m` | call | 3 |
| `+estimation/RunSmoothing.m` | `+estimation/StateDefinition.m` | call | 1 |
| `+estimation/RunStateReconstruction.m` | `+estimation/BuildDiagnostics.m` | call | 1 |
| `+estimation/RunStateReconstruction.m` | `+estimation/BuildEstimationReport.m` | call | 1 |
| `+estimation/RunStateReconstruction.m` | `+estimation/BuildInputProvenance.m` | call | 1 |
| `+estimation/RunStateReconstruction.m` | `+estimation/BuildMeasurementTimeline.m` | call | 1 |
| `+estimation/RunStateReconstruction.m` | `+estimation/BuildNoiseModels.m` | call | 1 |
| `+estimation/RunStateReconstruction.m` | `+estimation/CompareEstimators.m` | call | 1 |
| `+estimation/RunStateReconstruction.m` | `+estimation/CreateEKF.m` | call | 1 |
| `+estimation/RunStateReconstruction.m` | `+estimation/CreateUKF.m` | call | 1 |
| `+estimation/RunStateReconstruction.m` | `+estimation/EstimationConfig.m` | call | 1 |
| `+estimation/RunStateReconstruction.m` | `+estimation/EvaluateAgainstGroundTruth.m` | call | 1 |
| `+estimation/RunStateReconstruction.m` | `+estimation/ExportEstimationResults.m` | call | 1 |
| `+estimation/RunStateReconstruction.m` | `+estimation/InitializeState.m` | call | 1 |
| `+estimation/RunStateReconstruction.m` | `+estimation/LoadPreprocessedRun.m` | call | 1 |
| `+estimation/RunStateReconstruction.m` | `+estimation/MeasurementModel.m` | call | 1 |
| `+estimation/RunStateReconstruction.m` | `+estimation/ProjectPaths.m` | call | 2 |
| `+estimation/RunStateReconstruction.m` | `+estimation/RunFilter.m` | call | 5 |
| `+estimation/RunStateReconstruction.m` | `+estimation/RunSmoothing.m` | call | 5 |
| `+estimation/RunStateReconstruction.m` | `+estimation/StateTransitionModel.m` | call | 1 |
| `+estimation/RunStateReconstruction.m` | `+estimation/ValidateEstimationConfig.m` | call | 1 |
| `+estimation/RunStateReconstruction.m` | `+estimation/ValidatePreprocessedRun.m` | call | 1 |
| `+estimation/SensorHealthMonitor.m` | `+estimation/EstimationConfig.m` | call | 1 |
| `+estimation/StateTransitionJacobian.m` | `+estimation/AttitudeKinematics.m` | call | 1 |
| `+estimation/StateTransitionJacobian.m` | `+estimation/StateDefinition.m` | call | 1 |
| `+estimation/StateTransitionModel.m` | `+coordinates/Euler2DCM.m` | call | 1 |
| `+estimation/StateTransitionModel.m` | `+dynamics/GravityModel.m` | call | 2 |
| `+estimation/StateTransitionModel.m` | `+estimation/StateDefinition.m` | call | 1 |
| `+flightscenario/BuildScenarioTimeline.m` | `+flightscenario/ScenarioConfig.m` | call | 1 |
| `+flightscenario/BuildScenarioTimeline.m` | `+flightscenario/ValidateScenario.m` | call | 2 |
| `+flightscenario/BuildScenarioTimeline.m` | `+flightscenario/WindProfile.m` | call | 2 |
| `+flightscenario/ScenarioConfig.m` | `+config/AircraftConfig.m` | call | 1 |
| `+flightscenario/ScenarioConfig.m` | `+flightscenario/ValidateScenario.m` | call | 5 |
| `+flightscenario/SmoothControlProfile.m` | `+flightscenario/WindProfile.m` | call | 3 |
| `+flightscenario/ValidateScenario.m` | `+flightscenario/BuildScenarioTimeline.m` | call | 2 |
| `+flightscenario/ValidateScenario.m` | `+flightscenario/ScenarioConfig.m` | call | 2 |
| `+flightscenario/WindProfile.m` | `+flightscenario/SmoothControlProfile.m` | call | 3 |
| `+groundtruthtelemetry/BuildGroundTruthTelemetry.m` | `+groundtruthtelemetry/BuildJSBSimInitialization.m` | call | 1 |
| `+groundtruthtelemetry/BuildGroundTruthTelemetry.m` | `+groundtruthtelemetry/BuildJSBSimOutput.m` | call | 1 |
| `+groundtruthtelemetry/BuildGroundTruthTelemetry.m` | `+groundtruthtelemetry/BuildJSBSimRun.m` | call | 1 |
| `+groundtruthtelemetry/BuildGroundTruthTelemetry.m` | `+groundtruthtelemetry/BuildJSBSimScript.m` | call | 1 |
| `+groundtruthtelemetry/BuildGroundTruthTelemetry.m` | `+groundtruthtelemetry/ConvertGroundTruthState.m` | call | 1 |
| `+groundtruthtelemetry/BuildGroundTruthTelemetry.m` | `+groundtruthtelemetry/DetectTermination.m` | call | 1 |
| `+groundtruthtelemetry/BuildGroundTruthTelemetry.m` | `+groundtruthtelemetry/RunJSBSim.m` | call | 1 |
| `+groundtruthtelemetry/BuildGroundTruthTelemetry.m` | `+groundtruthtelemetry/ValidateGroundTruthTelemetry.m` | call | 1 |
| `+groundtruthtelemetry/BuildJSBSimScript.m` | `+flightscenario/BuildControlSchedule.m` | call | 1 |
| `+groundtruthtelemetry/GenerateGroundTruth.m` | `+groundtruthtelemetry/BuildJSBSimInitialization.m` | call | 1 |
| `+groundtruthtelemetry/GenerateGroundTruth.m` | `+groundtruthtelemetry/BuildJSBSimOutput.m` | call | 1 |
| `+groundtruthtelemetry/GenerateGroundTruth.m` | `+groundtruthtelemetry/BuildJSBSimRun.m` | call | 1 |
| `+groundtruthtelemetry/GenerateGroundTruth.m` | `+groundtruthtelemetry/BuildJSBSimScript.m` | call | 1 |
| `+groundtruthtelemetry/GenerateGroundTruth.m` | `+groundtruthtelemetry/ConvertGroundTruthState.m` | call | 1 |
| `+groundtruthtelemetry/GenerateGroundTruth.m` | `+groundtruthtelemetry/RunJSBSim.m` | call | 1 |
| `+noisemodels/AirspeedNoiseModel.m` | `+noisemodels/DeriveStreamSeed.m` | call | 1 |
| `+noisemodels/BuildSensorNoiseModels.m` | `+noisemodels/SensorNoiseConfig.m` | call | 1 |
| `+noisemodels/BuildSensorNoiseModels.m` | `+noisemodels/ValidateSensorNoiseConfig.m` | call | 1 |
| `+noisemodels/GNSSBiasModel.m` | `+noisemodels/MakeAxisStreams.m` | call | 1 |
| `+noisemodels/GNSSNoiseModel.m` | `+noisemodels/MakeAxisStreams.m` | call | 2 |
| `+noisemodels/GNSSNoiseModel.m` | `+noisemodels/RandnAxes.m` | call | 1 |
| `+noisemodels/GenerateSensorNoise.m` | `+noisemodels/AirspeedNoiseModel.m` | call | 1 |
| `+noisemodels/GenerateSensorNoise.m` | `+noisemodels/GNSSBiasModel.m` | call | 1 |
| `+noisemodels/GenerateSensorNoise.m` | `+noisemodels/GNSSNoiseModel.m` | call | 1 |
| `+noisemodels/GenerateSensorNoise.m` | `+noisemodels/IMUBiasModel.m` | call | 1 |
| `+noisemodels/GenerateSensorNoise.m` | `+noisemodels/IMUNoiseModel.m` | call | 1 |
| `+noisemodels/GenerateSensorNoise.m` | `+noisemodels/IMUScaleFactorModel.m` | call | 1 |
| `+noisemodels/GenerateSensorNoise.m` | `+noisemodels/MagnetometerNoiseModel.m` | call | 1 |
| `+noisemodels/GenerateSensorNoise.m` | `+noisemodels/SensorNoiseConfig.m` | call | 1 |
| `+noisemodels/IMUBiasModel.m` | `+noisemodels/MakeAxisStreams.m` | call | 4 |
| `+noisemodels/IMUBiasModel.m` | `+noisemodels/RandnAxes.m` | call | 4 |
| `+noisemodels/IMUNoiseModel.m` | `+noisemodels/MakeAxisStreams.m` | call | 2 |
| `+noisemodels/IMUNoiseModel.m` | `+noisemodels/RandnAxes.m` | call | 2 |
| `+noisemodels/IMUScaleFactorModel.m` | `+noisemodels/MakeAxisStreams.m` | call | 2 |
| `+noisemodels/IMUScaleFactorModel.m` | `+noisemodels/RandnAxes.m` | call | 2 |
| `+noisemodels/IMUScaleFactorModel.m` | `+noisemodels/SensorNoiseConfig.m` | call | 1 |
| `+noisemodels/MagnetometerNoiseModel.m` | `+noisemodels/MakeAxisStreams.m` | call | 1 |
| `+noisemodels/MagnetometerNoiseModel.m` | `+noisemodels/RandnAxes.m` | call | 1 |
| `+noisemodels/MakeAxisStreams.m` | `+noisemodels/DeriveStreamSeed.m` | call | 2 |
| `+noisemodels/ValidateSensorNoiseConfig.m` | `+sensormodels/ValidateSensorConfig.m` | call | 7 |
| `+noisemodels/ValidateSensorNoiseConfig.m` | `+sensorsimulation/ValidateSensorSimulationInput.m` | call | 7 |
| `+preprocessing/BuildAlignedSensorData.m` | `+preprocessing/SensorDataContracts.m` | call | 1 |
| `+preprocessing/BuildAlignedSensorData.m` | `+preprocessing/ValidatePreprocessingConfig.m` | call | 1 |
| `+preprocessing/BuildPreprocessingReport.m` | `+preprocessing/SensorDataContracts.m` | call | 1 |
| `+preprocessing/BuildPreprocessingReport.m` | `+preprocessing/ValidatePreprocessingConfig.m` | call | 1 |
| `+preprocessing/DetectSensorOutliers.m` | `+preprocessing/SensorDataContracts.m` | call | 1 |
| `+preprocessing/DetectSensorOutliers.m` | `+preprocessing/ValidatePreprocessingConfig.m` | call | 1 |
| `+preprocessing/DetectSensorOutliers.m` | `+resilience/RunResilienceTests.m` | call | 2 |
| `+preprocessing/DiscoverRuns.m` | `+estimation/DiscoverRuns.m` | call | 1 |
| `+preprocessing/DiscoverRuns.m` | `+preprocessing/InspectRun.m` | call | 9 |
| `+preprocessing/DiscoverRuns.m` | `+preprocessing/PreprocessingConfig.m` | call | 1 |
| `+preprocessing/DiscoverRuns.m` | `+preprocessing/ProjectPaths.m` | call | 1 |
| `+preprocessing/DiscoverRuns.m` | `+preprocessing/SensorDataContracts.m` | call | 1 |
| `+preprocessing/DiscoverRuns.m` | `+preprocessing/ValidatePreprocessingConfig.m` | call | 1 |
| `+preprocessing/ExportPreprocessedData.m` | `+preprocessing/SensorDataContracts.m` | call | 5 |
| `+preprocessing/ExportPreprocessedData.m` | `+preprocessing/ValidatePreprocessingConfig.m` | call | 1 |
| `+preprocessing/GetPreprocessingReport.m` | `+preprocessing/ProjectPaths.m` | call | 1 |
| `+preprocessing/InspectRun.m` | `+estimation/InspectRun.m` | call | 1 |
| `+preprocessing/InspectRun.m` | `+preprocessing/DiscoverRuns.m` | call | 3 |
| `+preprocessing/InspectRun.m` | `+preprocessing/LoadSensorData.m` | call | 8 |
| `+preprocessing/InspectRun.m` | `+preprocessing/PreprocessingConfig.m` | call | 1 |
| `+preprocessing/InspectRun.m` | `+preprocessing/ProjectPaths.m` | call | 1 |
| `+preprocessing/InspectRun.m` | `+preprocessing/SensorDataContracts.m` | call | 4 |
| `+preprocessing/InspectRun.m` | `+preprocessing/ValidatePreprocessingConfig.m` | call | 1 |
| `+preprocessing/InspectSensorQuality.m` | `+preprocessing/SensorDataContracts.m` | call | 1 |
| `+preprocessing/InspectSensorQuality.m` | `+preprocessing/ValidatePreprocessingConfig.m` | call | 1 |
| `+preprocessing/LoadSensorData.m` | `+preprocessing/InspectRun.m` | call | 6 |
| `+preprocessing/LoadSensorData.m` | `+preprocessing/NormalizeSensorSchema.m` | call | 1 |
| `+preprocessing/LoadSensorData.m` | `+preprocessing/NormalizeSensorUnits.m` | call | 1 |
| `+preprocessing/LoadSensorData.m` | `+preprocessing/PreprocessingConfig.m` | call | 1 |
| `+preprocessing/LoadSensorData.m` | `+preprocessing/SensorDataContracts.m` | call | 1 |
| `+preprocessing/LoadSensorData.m` | `+preprocessing/ValidatePreprocessingConfig.m` | call | 1 |
| `+preprocessing/NormalizeSensorSchema.m` | `+preprocessing/SensorDataContracts.m` | call | 1 |
| `+preprocessing/NormalizeSensorUnits.m` | `+preprocessing/SensorDataContracts.m` | call | 1 |
| `+preprocessing/PreprocessRun.m` | `+estimation/InspectRun.m` | call | 1 |
| `+preprocessing/PreprocessRun.m` | `+preprocessing/BuildAlignedSensorData.m` | call | 1 |
| `+preprocessing/PreprocessRun.m` | `+preprocessing/BuildPreprocessingReport.m` | call | 1 |
| `+preprocessing/PreprocessRun.m` | `+preprocessing/DetectSensorOutliers.m` | call | 1 |
| `+preprocessing/PreprocessRun.m` | `+preprocessing/ExportPreprocessedData.m` | call | 1 |
| `+preprocessing/PreprocessRun.m` | `+preprocessing/InspectRun.m` | call | 3 |
| `+preprocessing/PreprocessRun.m` | `+preprocessing/InspectSensorQuality.m` | call | 1 |
| `+preprocessing/PreprocessRun.m` | `+preprocessing/LoadSensorData.m` | call | 1 |
| `+preprocessing/PreprocessRun.m` | `+preprocessing/PreprocessingConfig.m` | call | 1 |
| `+preprocessing/PreprocessRun.m` | `+preprocessing/ProcessSensorTimestamps.m` | call | 1 |
| `+preprocessing/PreprocessRun.m` | `+preprocessing/ProjectPaths.m` | call | 1 |
| `+preprocessing/PreprocessRun.m` | `+preprocessing/SensorDataContracts.m` | call | 1 |
| `+preprocessing/PreprocessRun.m` | `+preprocessing/ValidatePreprocessingConfig.m` | call | 1 |
| `+preprocessing/PreprocessingConfig.m` | `+preprocessing/ValidatePreprocessingConfig.m` | call | 1 |
| `+preprocessing/ProcessSensorTimestamps.m` | `+preprocessing/SensorDataContracts.m` | call | 1 |
| `+preprocessing/ProcessSensorTimestamps.m` | `+preprocessing/ValidatePreprocessingConfig.m` | call | 1 |
| `+preprocessing/ProcessSensorTimestamps.m` | `+resilience/RunResilienceTests.m` | call | 2 |
| `+preprocessing/ProjectPaths.m` | `+estimation/ProjectPaths.m` | call | 1 |
| `+preprocessing/QualityFlags.m` | `+resilience/RunResilienceTests.m` | call | 1 |
| `+preprocessing/RunPreprocessingStressTests.m` | `+preprocessing/BuildAlignedSensorData.m` | call | 12 |
| `+preprocessing/RunPreprocessingStressTests.m` | `+preprocessing/BuildPreprocessingReport.m` | call | 6 |
| `+preprocessing/RunPreprocessingStressTests.m` | `+preprocessing/DetectSensorOutliers.m` | call | 5 |
| `+preprocessing/RunPreprocessingStressTests.m` | `+preprocessing/DiscoverRuns.m` | call | 2 |
| `+preprocessing/RunPreprocessingStressTests.m` | `+preprocessing/ExportPreprocessedData.m` | call | 6 |
| `+preprocessing/RunPreprocessingStressTests.m` | `+preprocessing/GetPreprocessingReport.m` | call | 5 |
| `+preprocessing/RunPreprocessingStressTests.m` | `+preprocessing/InspectSensorQuality.m` | call | 6 |
| `+preprocessing/RunPreprocessingStressTests.m` | `+preprocessing/LoadSensorData.m` | call | 11 |
| `+preprocessing/RunPreprocessingStressTests.m` | `+preprocessing/NormalizeSensorSchema.m` | call | 2 |
| `+preprocessing/RunPreprocessingStressTests.m` | `+preprocessing/NormalizeSensorUnits.m` | call | 2 |
| `+preprocessing/RunPreprocessingStressTests.m` | `+preprocessing/PreprocessRun.m` | call | 10 |
| `+preprocessing/RunPreprocessingStressTests.m` | `+preprocessing/PreprocessingConfig.m` | call | 38 |
| `+preprocessing/RunPreprocessingStressTests.m` | `+preprocessing/ProcessSensorTimestamps.m` | call | 9 |
| `+preprocessing/RunPreprocessingStressTests.m` | `+preprocessing/ProjectPaths.m` | call | 11 |
| `+preprocessing/RunPreprocessingStressTests.m` | `+preprocessing/RunPreprocessingTests.m` | call | 49 |
| `+preprocessing/RunPreprocessingStressTests.m` | `+preprocessing/SensorDataContracts.m` | call | 8 |
| `+preprocessing/RunPreprocessingStressTests.m` | `+preprocessing/ValidatePreprocessingConfig.m` | call | 3 |
| `+preprocessing/RunPreprocessingTests.m` | `+config/AircraftConfig.m` | call | 1 |
| `+preprocessing/RunPreprocessingTests.m` | `+preprocessing/BuildAlignedSensorData.m` | call | 31 |
| `+preprocessing/RunPreprocessingTests.m` | `+preprocessing/BuildPreprocessingReport.m` | call | 23 |
| `+preprocessing/RunPreprocessingTests.m` | `+preprocessing/DetectSensorOutliers.m` | call | 9 |
| `+preprocessing/RunPreprocessingTests.m` | `+preprocessing/DiscoverRuns.m` | call | 4 |
| `+preprocessing/RunPreprocessingTests.m` | `+preprocessing/ExportPreprocessedData.m` | call | 22 |
| `+preprocessing/RunPreprocessingTests.m` | `+preprocessing/GetPreprocessingReport.m` | call | 13 |
| `+preprocessing/RunPreprocessingTests.m` | `+preprocessing/InspectRun.m` | call | 6 |
| `+preprocessing/RunPreprocessingTests.m` | `+preprocessing/InspectSensorQuality.m` | call | 11 |
| `+preprocessing/RunPreprocessingTests.m` | `+preprocessing/LoadSensorData.m` | call | 21 |
| `+preprocessing/RunPreprocessingTests.m` | `+preprocessing/NormalizeSensorSchema.m` | call | 6 |
| `+preprocessing/RunPreprocessingTests.m` | `+preprocessing/NormalizeSensorUnits.m` | call | 4 |
| `+preprocessing/RunPreprocessingTests.m` | `+preprocessing/PreprocessRun.m` | call | 34 |
| `+preprocessing/RunPreprocessingTests.m` | `+preprocessing/PreprocessingConfig.m` | call | 89 |
| `+preprocessing/RunPreprocessingTests.m` | `+preprocessing/ProcessSensorTimestamps.m` | call | 27 |
| `+preprocessing/RunPreprocessingTests.m` | `+preprocessing/ProjectPaths.m` | call | 25 |
| `+preprocessing/RunPreprocessingTests.m` | `+preprocessing/QualityFlags.m` | call | 2 |
| `+preprocessing/RunPreprocessingTests.m` | `+preprocessing/RunPreprocessingStressTests.m` | call | 407 |
| `+preprocessing/RunPreprocessingTests.m` | `+preprocessing/SensorDataContracts.m` | call | 12 |
| `+preprocessing/RunPreprocessingTests.m` | `+preprocessing/ValidatePreprocessingConfig.m` | call | 9 |
| `+preprocessing/ValidatePreprocessingConfig.m` | `+preprocessing/SensorDataContracts.m` | call | 1 |
| `+resilience/AnalyzeBranch.m` | `+estimation/BuildMeasurementTimeline.m` | call | 1 |
| `+resilience/AnalyzeBranch.m` | `+estimation/CalculateNISPerType.m` | call | 1 |
| `+resilience/AnalyzeBranch.m` | `+resilience/AnalyzeRecovery.m` | call | 1 |
| `+resilience/AnalyzeBranch.m` | `+resilience/MonitorNavigationModes.m` | call | 1 |
| `+resilience/AnalyzeBranch.m` | `+resilience/RunExperiment.m` | call | 31 |
| `+resilience/AnalyzeRecovery.m` | `+resilience/MonitorNavigationModes.m` | call | 1 |
| `+resilience/CompareBranches.m` | `+resilience/RunResilienceTests.m` | call | 1 |
| `+resilience/ExperimentDiagnosticsView.m` | `+estimation/BuildMeasurementTimeline.m` | call | 10 |
| `+resilience/ExperimentDiagnosticsView.m` | `+resilience/ExperimentResultsView.m` | call | 12 |
| `+resilience/ExperimentDiagnosticsView.m` | `+resilience/LoadExperiment.m` | call | 1 |
| `+resilience/ExperimentResultsView.m` | `+resilience/ExperimentDiagnosticsView.m` | call | 16 |
| `+resilience/ExperimentResultsView.m` | `+resilience/LoadExperiment.m` | call | 1 |
| `+resilience/ExportBlock12Handoff.m` | `ValidationLab/BuildValidationRun.m` | call | 3 |
| `+resilience/GetResilienceExport.m` | `+resilience/LoadExperiment.m` | call | 1 |
| `+resilience/MonitorNavigationModes.m` | `+estimation/BuildMeasurementTimeline.m` | call | 1 |
| `+resilience/PrepareBranchSource.m` | `+resilience/normalizeSensorFaultKind.m` | call | 2 |
| `+resilience/ResilienceConfig.m` | `+noisemodels/SensorNoiseConfig.m` | call | 1 |
| `+resilience/ResilienceGUI.m` | `+resilience/ExperimentDiagnosticsView.m` | call | 2 |
| `+resilience/ResilienceGUI.m` | `+resilience/ExperimentResultsView.m` | call | 2 |
| `+resilience/ResilienceGUI.m` | `+resilience/LoadExperiment.m` | call | 1 |
| `+resilience/ResilienceGUI.m` | `+resilience/ResilienceConfig.m` | call | 2 |
| `+resilience/ResilienceGUI.m` | `+resilience/ResolveSourceBounds.m` | call | 1 |
| `+resilience/ResilienceGUI.m` | `+resilience/RunExperiment.m` | call | 1 |
| `+resilience/ResilienceGUI.m` | `+resilience/RunResilienceMonteCarlo.m` | call | 1 |
| `+resilience/ResilienceGUI.m` | `+resilience/ValidateExperimentConfig.m` | call | 2 |
| `+resilience/ResolveSourceBounds.m` | `+preprocessing/InspectRun.m` | call | 1 |
| `+resilience/RunExperiment.m` | `+estimation/BuildMeasurementTimeline.m` | call | 1 |
| `+resilience/RunExperiment.m` | `+estimation/EstimationConfig.m` | call | 1 |
| `+resilience/RunExperiment.m` | `+estimation/LoadPreprocessedRun.m` | call | 1 |
| `+resilience/RunExperiment.m` | `+estimation/ProjectPaths.m` | call | 1 |
| `+resilience/RunExperiment.m` | `+estimation/RunStateReconstruction.m` | call | 1 |
| `+resilience/RunExperiment.m` | `+preprocessing/InspectRun.m` | call | 1 |
| `+resilience/RunExperiment.m` | `+preprocessing/PreprocessRun.m` | call | 1 |
| `+resilience/RunExperiment.m` | `+preprocessing/PreprocessingConfig.m` | call | 1 |
| `+resilience/RunExperiment.m` | `+resilience/AnalyzeBranch.m` | call | 4 |
| `+resilience/RunExperiment.m` | `+resilience/BuildEventSchedule.m` | call | 1 |
| `+resilience/RunExperiment.m` | `+resilience/CompareBranches.m` | call | 1 |
| `+resilience/RunExperiment.m` | `+resilience/ExportBlock12Handoff.m` | call | 1 |
| `+resilience/RunExperiment.m` | `+resilience/PrepareBranchSource.m` | call | 1 |
| `+resilience/RunExperiment.m` | `+resilience/ResilienceConfig.m` | call | 1 |
| `+resilience/RunExperiment.m` | `+resilience/ResiliencePlots.m` | call | 1 |
| `+resilience/RunExperiment.m` | `+resilience/SaveExperiment.m` | call | 5 |
| `+resilience/RunExperiment.m` | `+resilience/ValidateExperimentConfig.m` | call | 2 |
| `+resilience/RunExperiment.m` | `RunFullPipeline.m` | call | 1 |
| `+resilience/RunNavigationResilience.m` | `+resilience/LoadExperiment.m` | call | 1 |
| `+resilience/RunNavigationResilience.m` | `+resilience/ResilienceConfig.m` | call | 1 |
| `+resilience/RunNavigationResilience.m` | `+resilience/ResilienceGUI.m` | call | 2 |
| `+resilience/RunNavigationResilience.m` | `+resilience/RunExperiment.m` | call | 1 |
| `+resilience/RunNavigationResilience.m` | `+resilience/RunResilienceMonteCarlo.m` | call | 1 |
| `+resilience/RunResilienceMonteCarlo.m` | `+flightscenario/ScenarioConfig.m` | call | 1 |
| `+resilience/RunResilienceMonteCarlo.m` | `+preprocessing/InspectRun.m` | call | 1 |
| `+resilience/RunResilienceMonteCarlo.m` | `+resilience/LoadExperiment.m` | call | 2 |
| `+resilience/RunResilienceMonteCarlo.m` | `+resilience/ResilienceConfig.m` | call | 1 |
| `+resilience/RunResilienceMonteCarlo.m` | `+resilience/RunExperiment.m` | call | 1 |
| `+resilience/RunResilienceMonteCarlo.m` | `+resilience/RunResilienceTests.m` | call | 1 |
| `+resilience/RunResilienceMonteCarlo.m` | `+resilience/SaveExperiment.m` | call | 1 |
| `+resilience/RunResilienceMonteCarlo.m` | `+resilience/ValidateExperimentConfig.m` | call | 1 |
| `+resilience/RunResilienceTests.m` | `+estimation/BuildMeasurementTimeline.m` | call | 1 |
| `+resilience/RunResilienceTests.m` | `+estimation/EstimationConfig.m` | call | 2 |
| `+resilience/RunResilienceTests.m` | `+estimation/GetEstimationReport.m` | call | 1 |
| `+resilience/RunResilienceTests.m` | `+estimation/LoadPreprocessedRun.m` | call | 1 |
| `+resilience/RunResilienceTests.m` | `+estimation/ProjectPaths.m` | call | 1 |
| `+resilience/RunResilienceTests.m` | `+estimation/RunFilter.m` | call | 1 |
| `+resilience/RunResilienceTests.m` | `+estimation/RunStateReconstruction.m` | call | 3 |
| `+resilience/RunResilienceTests.m` | `+flightscenario/ScenarioConfig.m` | call | 1 |
| `+resilience/RunResilienceTests.m` | `+noisemodels/SensorNoiseConfig.m` | call | 2 |
| `+resilience/RunResilienceTests.m` | `+resilience/AnalyzeBranch.m` | call | 2 |
| `+resilience/RunResilienceTests.m` | `+resilience/AnalyzeRecovery.m` | call | 3 |
| `+resilience/RunResilienceTests.m` | `+resilience/BuildEventSchedule.m` | call | 8 |
| `+resilience/RunResilienceTests.m` | `+resilience/ExperimentDiagnosticsView.m` | call | 2 |
| `+resilience/RunResilienceTests.m` | `+resilience/ExperimentResultsView.m` | call | 4 |
| `+resilience/RunResilienceTests.m` | `+resilience/GetResilienceExport.m` | call | 2 |
| `+resilience/RunResilienceTests.m` | `+resilience/LoadExperiment.m` | call | 7 |
| `+resilience/RunResilienceTests.m` | `+resilience/PrepareBranchSource.m` | call | 1 |
| `+resilience/RunResilienceTests.m` | `+resilience/ResilienceConfig.m` | call | 10 |
| `+resilience/RunResilienceTests.m` | `+resilience/ResilienceGUI.m` | call | 4 |
| `+resilience/RunResilienceTests.m` | `+resilience/RunExperiment.m` | call | 3 |
| `+resilience/RunResilienceTests.m` | `+resilience/RunNavigationResilience.m` | call | 2 |
| `+resilience/RunResilienceTests.m` | `+resilience/RunResilienceMonteCarlo.m` | call | 3 |
| `+resilience/RunResilienceTests.m` | `+resilience/SaveExperiment.m` | call | 1 |
| `+resilience/RunResilienceTests.m` | `+resilience/ValidateExperimentConfig.m` | call | 17 |
| `+resilience/RunResilienceTests.m` | `+resilience/normalizeSensorFaultKind.m` | call | 3 |
| `+resilience/RunResilienceTests.m` | `RunFullPipeline.m` | call | 4 |
| `+resilience/ValidateExperimentConfig.m` | `+resilience/ResilienceConfig.m` | call | 1 |
| `+resilience/ValidateExperimentConfig.m` | `+resilience/RunResilienceTests.m` | call | 1 |
| `+resilience/ValidateExperimentConfig.m` | `+resilience/normalizeSensorFaultKind.m` | call | 1 |
| `+sensormodels/BuildIdealSensorTelemetry.m` | `+sensormodels/BuildSensorTimeline.m` | call | 4 |
| `+sensormodels/BuildIdealSensorTelemetry.m` | `+sensormodels/GenerateIdealAirData.m` | call | 1 |
| `+sensormodels/BuildIdealSensorTelemetry.m` | `+sensormodels/GenerateIdealGNSS.m` | call | 1 |
| `+sensormodels/BuildIdealSensorTelemetry.m` | `+sensormodels/GenerateIdealIMU.m` | call | 1 |
| `+sensormodels/BuildIdealSensorTelemetry.m` | `+sensormodels/GenerateIdealMagnetometer.m` | call | 1 |
| `+sensormodels/BuildIdealSensorTelemetry.m` | `+sensormodels/ValidateSensorConfig.m` | call | 1 |
| `+sensormodels/GenerateIdealAirData.m` | `+coordinates/Euler2Quaternion.m` | call | 1 |
| `+sensormodels/GenerateIdealAirData.m` | `+coordinates/Quaternion2DCM.m` | call | 1 |
| `+sensormodels/GenerateIdealAirData.m` | `+flightscenario/WindProfile.m` | call | 1 |
| `+sensormodels/GenerateIdealGNSS.m` | `+coordinates/Euler2Quaternion.m` | call | 1 |
| `+sensormodels/GenerateIdealGNSS.m` | `+coordinates/Quaternion2DCM.m` | call | 1 |
| `+sensormodels/GenerateIdealIMU.m` | `+coordinates/Euler2Quaternion.m` | call | 1 |
| `+sensormodels/GenerateIdealIMU.m` | `+dynamics/GravityModel.m` | call | 1 |
| `+sensormodels/GenerateIdealMagnetometer.m` | `+coordinates/Euler2Quaternion.m` | call | 1 |
| `+sensormodels/GenerateIdealMagnetometer.m` | `+coordinates/Quaternion2DCM.m` | call | 1 |
| `+sensormodels/ValidateIdealSensorTelemetry.m` | `+sensorsimulation/ValidateSensorSimulationInput.m` | call | 5 |
| `+sensormodels/ValidateSensorConfig.m` | `+noisemodels/ValidateSensorNoiseConfig.m` | call | 9 |
| `+sensormodels/ValidateSensorConfig.m` | `+sensorsimulation/ValidateSensorSimulationInput.m` | call | 9 |
| `+sensorsimulation/ApplySensorSimulation.m` | `+sensorsimulation/SimulateAirspeed.m` | call | 1 |
| `+sensorsimulation/ApplySensorSimulation.m` | `+sensorsimulation/SimulateGNSS.m` | call | 1 |
| `+sensorsimulation/ApplySensorSimulation.m` | `+sensorsimulation/SimulateIMU.m` | call | 1 |
| `+sensorsimulation/ApplySensorSimulation.m` | `+sensorsimulation/SimulateMagnetometer.m` | call | 1 |
| `+sensorsimulation/BuildSensorSimulation.m` | `+sensorsimulation/ApplySensorSimulation.m` | call | 1 |
| `+sensorsimulation/BuildSensorSimulation.m` | `+sensorsimulation/ValidateSensorSimulationInput.m` | call | 1 |
| `+sensorsimulation/SimulateGNSS.m` | `+coordinates/ECEF2LLA.m` | call | 1 |
| `+sensorsimulation/SimulateGNSS.m` | `+coordinates/NED2ECEF.m` | call | 1 |
| `+sensorsimulation/ValidateSensorSimulationInput.m` | `+noisemodels/ValidateSensorNoiseConfig.m` | call | 5 |
| `+sensorsimulation/ValidateSensorSimulationInput.m` | `+sensormodels/ValidateIdealSensorTelemetry.m` | call | 5 |
| `+sensorsimulation/ValidateSensorSimulationInput.m` | `+sensormodels/ValidateSensorConfig.m` | call | 5 |
| `+sensorsimulation/WriteSensorTelemetry.m` | `+sensorsimulation/SensorSimulationConfig.m` | call | 1 |
| `+sensorsimulation/WriteSensorTelemetry.m` | `+sensorsimulation/ValidateSensorSimulationInput.m` | call | 1 |
| `RunFullPipeline.m` | `+estimation/EstimationConfig.m` | call | 1 |
| `RunFullPipeline.m` | `+estimation/RunStateReconstruction.m` | call | 1 |
| `RunFullPipeline.m` | `+preprocessing/DiscoverRuns.m` | call | 3 |
| `RunFullPipeline.m` | `+preprocessing/InspectRun.m` | call | 1 |
| `RunFullPipeline.m` | `+preprocessing/PreprocessRun.m` | call | 1 |
| `RunFullPipeline.m` | `+preprocessing/PreprocessingConfig.m` | call | 5 |
| `RunFullPipeline.m` | `+resilience/ExperimentDiagnosticsView.m` | call | 1 |
| `RunFullPipeline.m` | `+resilience/ExperimentResultsView.m` | call | 1 |
| `RunFullPipeline.m` | `+resilience/LoadExperiment.m` | call | 1 |
| `RunFullPipeline.m` | `+resilience/ResilienceConfig.m` | call | 4 |
| `RunFullPipeline.m` | `+resilience/RunExperiment.m` | call | 1 |
| `RunFullPipeline.m` | `+resilience/RunNavigationResilience.m` | call | 1 |
| `RunFullPipeline.m` | `+resilience/RunResilienceMonteCarlo.m` | call | 1 |
| `RunFullPipeline.m` | `+resilience/RunResilienceTests.m` | call | 2 |
| `RunFullPipeline.m` | `production/GenerateProductionRun.m` | call | 1 |
| `ValidationLab/BuildValidationRun.m` | `+noisemodels/GenerateSensorNoise.m` | call | 1 |
| `ValidationLab/BuildValidationRun.m` | `+noisemodels/SensorNoiseConfig.m` | call | 1 |
| `ValidationLab/BuildValidationRun.m` | `+resilience/ExportBlock12Handoff.m` | call | 2 |
| `ValidationLab/BuildValidationRun.m` | `+sensormodels/BuildSensorTimeline.m` | call | 4 |
| `ValidationLab/BuildValidationRun.m` | `+sensormodels/GenerateIdealAirData.m` | call | 1 |
| `ValidationLab/BuildValidationRun.m` | `+sensormodels/GenerateIdealGNSS.m` | call | 1 |
| `ValidationLab/BuildValidationRun.m` | `+sensormodels/GenerateIdealIMU.m` | call | 1 |
| `ValidationLab/BuildValidationRun.m` | `+sensormodels/GenerateIdealMagnetometer.m` | call | 1 |
| `ValidationLab/BuildValidationRun.m` | `+sensorsimulation/WriteSensorTelemetry.m` | call | 1 |
| `ValidationLab/BuildValidationRun.m` | `ValidationLab/GenerateAnalyticGroundTruth.m` | call | 1 |
| `ValidationLab/GenerateAnalyticGroundTruth.m` | `+coordinates/Euler2DCM.m` | call | 1 |
| `ValidationLab/GenerateAnalyticGroundTruth.m` | `+estimation/ConvertNED2LLA.m` | call | 1 |
| `ValidationLab/RunMonteCarlo.m` | `+estimation/CalculateNISPerType.m` | call | 6 |
| `ValidationLab/RunMonteCarlo.m` | `+estimation/CalculateSensorContribution.m` | call | 4 |
| `ValidationLab/RunMonteCarlo.m` | `+estimation/ChiSquareQuantile.m` | call | 2 |
| `ValidationLab/RunMonteCarlo.m` | `+estimation/EstimationConfig.m` | call | 1 |
| `ValidationLab/RunMonteCarlo.m` | `+estimation/ProjectPaths.m` | call | 1 |
| `ValidationLab/RunMonteCarlo.m` | `+estimation/RunStateReconstruction.m` | call | 1 |
| `ValidationLab/RunMonteCarlo.m` | `+estimation/StateDefinition.m` | call | 1 |
| `ValidationLab/RunMonteCarlo.m` | `+preprocessing/PreprocessRun.m` | call | 1 |
| `ValidationLab/RunMonteCarlo.m` | `+preprocessing/PreprocessingConfig.m` | call | 1 |
| `ValidationLab/RunMonteCarlo.m` | `ValidationLab/BuildValidationRun.m` | call | 1 |
| `production/BuildGenerationConfig.m` | `production/GenerateProductionRun.m` | call | 1 |
| `production/ExecuteProductionRun.m` | `+flightscenario/BuildScenarioTimeline.m` | call | 1 |
| `production/ExecuteProductionRun.m` | `+flightscenario/ScenarioConfig.m` | call | 1 |
| `production/ExecuteProductionRun.m` | `+groundtruthtelemetry/BuildGroundTruthTelemetry.m` | call | 1 |
| `production/ExecuteProductionRun.m` | `+noisemodels/ApplySensorNoise.m` | call | 1 |
| `production/ExecuteProductionRun.m` | `+noisemodels/GenerateSensorNoise.m` | call | 1 |
| `production/ExecuteProductionRun.m` | `+noisemodels/SensorNoiseConfig.m` | call | 1 |
| `production/ExecuteProductionRun.m` | `+sensormodels/BuildIdealSensorTelemetry.m` | call | 1 |
| `production/ExecuteProductionRun.m` | `+sensormodels/SensorConfig.m` | call | 1 |
| `production/ExecuteProductionRun.m` | `+sensorsimulation/BuildSensorSimulation.m` | call | 1 |
| `production/ExecuteProductionRun.m` | `+sensorsimulation/SensorSimulationConfig.m` | call | 1 |
| `production/ExecuteProductionRun.m` | `+sensorsimulation/WriteSensorTelemetry.m` | call | 1 |
| `production/GenerateProductionRun.m` | `+flightscenario/BuildScenarioTimeline.m` | call | 1 |
| `production/GenerateProductionRun.m` | `+flightscenario/ScenarioConfig.m` | call | 1 |
| `production/GenerateProductionRun.m` | `+groundtruthtelemetry/BuildGroundTruthTelemetry.m` | call | 1 |
| `production/GenerateProductionRun.m` | `+noisemodels/ApplySensorNoise.m` | call | 1 |
| `production/GenerateProductionRun.m` | `+noisemodels/GenerateSensorNoise.m` | call | 1 |
| `production/GenerateProductionRun.m` | `+noisemodels/SensorNoiseConfig.m` | call | 1 |
| `production/GenerateProductionRun.m` | `+sensormodels/BuildIdealSensorTelemetry.m` | call | 1 |
| `production/GenerateProductionRun.m` | `+sensormodels/BuildSensorTimeline.m` | call | 4 |
| `production/GenerateProductionRun.m` | `+sensormodels/SensorConfig.m` | call | 1 |
| `production/GenerateProductionRun.m` | `+sensorsimulation/BuildSensorSimulation.m` | call | 1 |
| `production/GenerateProductionRun.m` | `+sensorsimulation/SensorSimulationConfig.m` | call | 1 |
| `production/GenerateProductionRun.m` | `+sensorsimulation/WriteSensorTelemetry.m` | call | 1 |
| `production/GenerateProductionRun.m` | `production/ApplyScenarioSensorEvents.m` | call | 1 |
| `production/GenerateProductionRun.m` | `production/BuildGenerationConfig.m` | call | 1 |
| `production/GenerateProductionRun.m` | `production/CreateProductionRun.m` | call | 1 |
| `production/GenerateProductionRun.m` | `production/FinalizeProductionRun.m` | call | 1 |
| `production/GenerateProductionRun.m` | `production/ProductionRunConfig.m` | call | 1 |
| `production/GenerateProductionRun.m` | `production/RegisterProductionRun.m` | call | 1 |
| `production/GenerateProductionRun.m` | `production/ValidateProductionRun.m` | call | 1 |
| `production/GenerateProductionRun.m` | `production/WriteGroundTruthTelemetry.m` | call | 1 |
| `production/GenerateProductionRun.m` | `production/WriteIdealSensorTelemetry.m` | call | 1 |
| `production/GenerateProductionRun.m` | `production/WriteRunMetadata.m` | call | 1 |
| `production/ProductionRunConfig.m` | `+flightscenario/ScenarioConfig.m` | call | 1 |

## Unresolved qualified calls (possible dynamic dispatch or external API)

| Call | Sites | Callers (first 3) |
|---|---|---|
| `A.CovDiag` | 2 | `+resilience/RunResilienceTests.m` |
| `A.GroundSpeedEst_mps` | 1 | `+estimation/RunFilter.m` |
| `A.NEES` | 1 | `RunFullPipeline.m` |
| `A.QbarFromTAS_Pa` | 1 | `+estimation/RunFilter.m` |
| `A.Qbar_Pa` | 1 | `+estimation/RunFilter.m` |
| `A.Recovery` | 1 | `+resilience/ExperimentDiagnosticsView.m` |
| `A.SourceRowIdx` | 1 | `+estimation/RunFilter.m` |
| `A.State` | 2 | `+resilience/RunResilienceTests.m` |
| `A.TAS_mps` | 1 | `+estimation/RunFilter.m` |
| `A.Time_s` | 1 | `+estimation/RunFilter.m` |
| `A.Windows` | 4 | `+resilience/ExperimentDiagnosticsView.m`, `+resilience/ExperimentResultsView.m`, `+resilience/RunResilienceTests.m` |
| `Accuracy.PositionBound_m` | 2 | `+resilience/ValidateExperimentConfig.m` |
| `AddEventButton.ButtonPushedFcn` | 1 | `+resilience/RunResilienceTests.m` |
| `Air.AgeOk` | 3 | `+preprocessing/RunPreprocessingStressTests.m` |
| `Air.AlignedValid` | 3 | `+preprocessing/RunPreprocessingStressTests.m`, `+preprocessing/RunPreprocessingTests.m` |
| `Air.SampleAge_s` | 1 | `+preprocessing/RunPreprocessingTests.m` |
| `Air.SourceAvailable` | 1 | `+preprocessing/RunPreprocessingStressTests.m` |
| `Air.SourceMeasurementValid` | 1 | `+preprocessing/RunPreprocessingStressTests.m` |
| `Air.SourceRowIdx` | 5 | `+preprocessing/RunPreprocessingStressTests.m`, `+preprocessing/RunPreprocessingTests.m` |
| `Air.SourceTime_s` | 2 | `+preprocessing/RunPreprocessingStressTests.m` |
| `Air.TrueAirspeed_mps` | 1 | `+preprocessing/RunPreprocessingTests.m` |
| `Air.WithinCoverage` | 3 | `+preprocessing/RunPreprocessingStressTests.m`, `+preprocessing/RunPreprocessingTests.m` |
| `AirData.Available` | 1 | `+sensorsimulation/WriteSensorTelemetry.m` |
| `AirData.DynamicPressure_Pa` | 3 | `+noisemodels/ApplySensorNoise.m`, `+sensorsimulation/WriteSensorTelemetry.m`, `production/WriteIdealSensorTelemetry.m` |
| `AirData.Time_s` | 2 | `+sensorsimulation/WriteSensorTelemetry.m`, `production/WriteIdealSensorTelemetry.m` |
| `AirData.TrueAirspeed_mps` | 2 | `+sensorsimulation/WriteSensorTelemetry.m`, `production/WriteIdealSensorTelemetry.m` |
| `AirRaw.Available` | 1 | `+preprocessing/RunPreprocessingTests.m` |
| `Aligned.Time_s` | 2 | `+preprocessing/RunPreprocessingStressTests.m` |
| `Analysis.Windows` | 2 | `+resilience/CompareBranches.m` |
| `Attitude.SourceRowsMag` | 1 | `+estimation/RunFilter.m` |
| `Audit.FoundFiles` | 1 | `+preprocessing/RunPreprocessingTests.m` |
| `Availability.Available` | 1 | `+resilience/AnalyzeRecovery.m` |
| `Availability.Time_s` | 2 | `+resilience/AnalyzeRecovery.m` |
| `B.CovDiag` | 2 | `+resilience/RunResilienceTests.m` |
| `B.NEES` | 1 | `RunFullPipeline.m` |
| `B.RealizedWindow_s` | 1 | `+resilience/CompareBranches.m` |
| `B.State` | 2 | `+resilience/RunResilienceTests.m` |
| `Binding.Jacobian` | 3 | `+estimation/RunFilter.m` |
| `Binding.Meas` | 1 | `+estimation/RunFilter.m` |
| `Binding.MeasBuilder` | 1 | `+estimation/RunFilter.m` |
| `C.CovDiagPeak` | 1 | `+resilience/ResiliencePlots.m` |
| `Callbacks.CollectConfig` | 5 | `+resilience/RunResilienceTests.m` |
| `Callbacks.Load` | 2 | `+resilience/RunResilienceTests.m` |
| `Callbacks.Validate` | 2 | `+resilience/RunResilienceTests.m` |
| `Cfg.Events` | 8 | `+resilience/RunResilienceTests.m` |
| `Cfg.Presets` | 2 | `+resilience/RunResilienceTests.m` |
| `Cfg0.Presets` | 1 | `+resilience/ResilienceGUI.m` |
| `Check.Issues` | 1 | `+resilience/ResilienceGUI.m` |
| `Check.Warnings` | 1 | `+resilience/ResilienceGUI.m` |
| `Comparison.Explanations` | 1 | `+resilience/CompareBranches.m` |
| `Comparison.Pairs` | 1 | `+resilience/CompareBranches.m` |
| `Config.Events` | 4 | `+resilience/ResilienceConfig.m`, `+resilience/RunExperiment.m` |
| `Config.Recovery` | 1 | `+resilience/AnalyzeRecovery.m` |
| `ConfigGrid.Children` | 3 | `+resilience/RunResilienceTests.m` |
| `Consider.Pc` | 3 | `+estimation/InitializeConsider.m` |
| `Consider.Pxc` | 1 | `+estimation/ConsiderInitCrossCovariance.m` |
| `Consider.SigB` | 1 | `+estimation/InitializeConsider.m` |
| `Covariance.CovDiagEnd` | 1 | `+resilience/ExperimentDiagnosticsView.m` |
| `Covariance.CovDiagPeak` | 1 | `+resilience/ExperimentDiagnosticsView.m` |
| `CurrentCodeDefaults.Description` | 1 | `+preprocessing/RunPreprocessingTests.m` |
| `DataD.ReportText` | 1 | `+resilience/RunResilienceTests.m` |
| `DataF.ReportText` | 1 | `+resilience/RunResilienceTests.m` |
| `Debug.TraceFile` | 1 | `+estimation/RunFilter.m` |
| `Definition.Names` | 1 | `+estimation/StateDefinition.m` |
| `Definition.Units` | 1 | `+estimation/StateDefinition.m` |
| `Diagnostics.DisagreementSigmaGate` | 1 | `+estimation/DetectModelMismatch.m` |
| `Diagnostics.MismatchWindow_s` | 1 | `+estimation/CalculateIntegrityIndex.m` |
| `Digest.digest` | 1 | `production/BuildGenerationConfig.m` |
| `Digest.update` | 1 | `production/BuildGenerationConfig.m` |
| `Disagreement.Intervals` | 3 | `+estimation/BuildInvestigationEvents.m`, `+estimation/DetectModelMismatch.m` |
| `E.RequestedWindow_s` | 2 | `+resilience/AnalyzeBranch.m` |
| `E.Time_s` | 1 | `RunFullPipeline.m` |
| `E.Valid` | 1 | `RunFullPipeline.m` |
| `EKF.NIS` | 1 | `RunFullPipeline.m` |
| `EKF.Time_s` | 1 | `RunFullPipeline.m` |
| `Ensemble.ConsistentAtCheckpoint` | 2 | `ValidationLab/RunMonteCarlo.m` |
| `Ensemble.Lower` | 1 | `ValidationLab/RunMonteCarlo.m` |
| `Ensemble.NEESMeanAtCheckpoints` | 1 | `ValidationLab/RunMonteCarlo.m` |
| `Ensemble.TrialsAtCheckpoint` | 1 | `ValidationLab/RunMonteCarlo.m` |
| `Ensemble.Upper` | 1 | `ValidationLab/RunMonteCarlo.m` |
| `Estimate.CovDiag` | 2 | `+estimation/CalculateEstimationMetrics.m` |
| `Estimate.CovFull` | 2 | `+estimation/CalculateEstimationMetrics.m` |
| `Estimate.CovFullProtected` | 1 | `+estimation/CalculateEstimationMetrics.m` |
| `Estimate.State` | 10 | `+estimation/CalculateEstimationMetrics.m` |
| `Estimate.Time_s` | 2 | `+estimation/CalculateEstimationMetrics.m` |
| `Estimate.Valid` | 1 | `+estimation/CalculateEstimationMetrics.m` |
| `EstimationResults.mat` | 2 | `+resilience/RunExperiment.m`, `+resilience/RunResilienceTests.m` |
| `Ev.Eligible` | 2 | `+resilience/MonitorNavigationModes.m` |
| `Ev.NEES` | 1 | `+resilience/RunResilienceMonteCarlo.m` |
| `Ev.RequestedWindow_s` | 2 | `+resilience/AnalyzeRecovery.m` |
| `Ev.SampleIdx` | 2 | `+resilience/PrepareBranchSource.m` |
| `Ev.Time_s` | 4 | `+resilience/MonitorNavigationModes.m` |
| `EvalError.PositionError3D_m` | 1 | `+resilience/AnalyzeRecovery.m` |
| `EvalError.Time_s` | 1 | `+resilience/AnalyzeRecovery.m` |
| `Event.Indices` | 2 | `+resilience/ResilienceGUI.m` |
| `Events.Eligible` | 3 | `+estimation/RunFilter.m` |
| `Events.ExclusionReason` | 2 | `+estimation/BuildInvestigationEvents.m` |
| `Events.GPSOutage` | 1 | `production/ApplyScenarioSensorEvents.m` |
| `Events.SegmentID` | 5 | `+estimation/InitializeState.m`, `+estimation/RunFilter.m` |
| `Events.SourceRowIdx` | 16 | `+estimation/BuildInvestigationEvents.m`, `+estimation/InitializeState.m`, `+estimation/RunFilter.m` |
| `Events.Stream` | 1 | `+estimation/BuildInvestigationEvents.m` |
| `Events.Time_s` | 12 | `+estimation/BuildInvestigationEvents.m`, `+estimation/InitializeState.m`, `+estimation/RunFilter.m` |
| `Events.Type` | 9 | `+estimation/RunFilter.m` |
| `Events.Z` | 25 | `+estimation/InitializeState.m`, `+estimation/RunFilter.m` |
| `Evidence.EligibleGNSSPosition` | 2 | `+resilience/AnalyzeRecovery.m`, `+resilience/RunResilienceTests.m` |
| `Evidence.EligibleGNSSVelocity` | 2 | `+resilience/AnalyzeRecovery.m`, `+resilience/RunResilienceTests.m` |
| `Evidence.UsableGNSS` | 1 | `+resilience/AnalyzeRecovery.m` |
| `Execution.ValueChangedFcn` | 1 | `+resilience/RunResilienceTests.m` |
| `Extra.B_NED_T` | 1 | `+estimation/MeasurementModel.m` |
| `F.CovDiag` | 2 | `+resilience/RunResilienceTests.m` |
| `FigGrid.Children` | 1 | `+resilience/RunResilienceTests.m` |
| `Figure.Children` | 1 | `+resilience/RunResilienceTests.m` |
| `Files.createDirectories` | 1 | `+preprocessing/PreprocessRun.m` |
| `Files.createDirectory` | 1 | `+preprocessing/PreprocessRun.m` |
| `Filter.State` | 2 | `+estimation/RunFilter.m` |
| `FinalRegistry.Runs` | 3 | `production/RegisterProductionRun.m` |
| `First.SourceRowIdx` | 1 | `+preprocessing/RunPreprocessingStressTests.m` |
| `Flags.BackwardTimestamp` | 2 | `+preprocessing/ProcessSensorTimestamps.m` |
| `Flags.NonFiniteTimestamp` | 3 | `+preprocessing/ProcessSensorTimestamps.m` |
| `Flags.StartupTransient` | 1 | `+preprocessing/RunPreprocessingTests.m` |
| `Flags.StatisticalOutlier` | 1 | `+preprocessing/RunPreprocessingTests.m` |
| `Flags.UnexpectedGap` | 2 | `+preprocessing/ProcessSensorTimestamps.m` |
| `Forward.CovDiag` | 7 | `+estimation/BuildEstimationReport.m`, `+estimation/CalculateConfidence.m`, `+estimation/CalculateIntegrityIndex.m` |
| `Forward.CovFull` | 3 | `+estimation/CalculateIntegrityIndex.m`, `+estimation/RunSmoothing.m` |
| `Forward.State` | 1 | `+estimation/RunSmoothing.m` |
| `Forward.Time_s` | 6 | `+estimation/BuildEstimationReport.m`, `+estimation/CalculateConfidence.m`, `+estimation/CalculateIntegrityIndex.m` |
| `ForwardEKF.CovDiag` | 1 | `+estimation/DetectModelMismatch.m` |
| `ForwardEKF.State` | 1 | `+estimation/DetectModelMismatch.m` |
| `ForwardEKF.Time_s` | 2 | `+estimation/BuildInvestigationEvents.m` |
| `ForwardUKF.CovDiag` | 1 | `+estimation/DetectModelMismatch.m` |
| `ForwardUKF.State` | 1 | `+estimation/DetectModelMismatch.m` |
| `Fwd.CovDiag` | 2 | `RunFullPipeline.m` |
| `Fwd.State` | 1 | `RunFullPipeline.m` |
| `Fwd.Time_s` | 6 | `+resilience/AnalyzeBranch.m`, `+resilience/GetResilienceExport.m`, `+resilience/RunResilienceMonteCarlo.m` |
| `G.Time_s` | 1 | `+resilience/GetResilienceExport.m` |
| `GNSS.Altitude_m` | 3 | `+noisemodels/ApplySensorNoise.m`, `+sensorsimulation/WriteSensorTelemetry.m`, `production/WriteIdealSensorTelemetry.m` |
| `GNSS.Available` | 2 | `+sensorsimulation/WriteSensorTelemetry.m`, `production/ApplyScenarioSensorEvents.m` |
| `GNSS.Latitude_rad` | 3 | `+noisemodels/ApplySensorNoise.m`, `+sensorsimulation/WriteSensorTelemetry.m`, `production/WriteIdealSensorTelemetry.m` |
| `GNSS.Longitude_rad` | 3 | `+noisemodels/ApplySensorNoise.m`, `+sensorsimulation/WriteSensorTelemetry.m`, `production/WriteIdealSensorTelemetry.m` |
| `GNSS.Time_s` | 3 | `+sensorsimulation/WriteSensorTelemetry.m`, `production/ApplyScenarioSensorEvents.m`, `production/WriteIdealSensorTelemetry.m` |
| `GNSS.Velocity_NED_mps` | 3 | `production/WriteIdealSensorTelemetry.m` |
| `GNSS.csv` | 1 | `+resilience/RunExperiment.m` |
| `GPSOutage.Window_s` | 2 | `RunFullPipeline.m` |
| `GT.Euler_rad` | 1 | `+estimation/EvaluateAgainstGroundTruth.m` |
| `GT.Time_s` | 1 | `+estimation/EvaluateAgainstGroundTruth.m` |
| `GT.VelocityBody_mps` | 1 | `+estimation/EvaluateAgainstGroundTruth.m` |
| `GroundTruth.AirDensity_kgpm3` | 3 | `+groundtruthtelemetry/DetectTermination.m`, `+sensormodels/GenerateIdealAirData.m`, `production/WriteGroundTruthTelemetry.m` |
| `GroundTruth.AngularRateBody_radps` | 1 | `+groundtruthtelemetry/DetectTermination.m` |
| `GroundTruth.Euler_rad` | 1 | `+groundtruthtelemetry/DetectTermination.m` |
| `GroundTruth.Time_s` | 7 | `+groundtruthtelemetry/DetectTermination.m`, `+sensormodels/GenerateIdealAirData.m`, `+sensormodels/GenerateIdealGNSS.m` |
| `GroundTruth.VelocityBody_mps` | 1 | `+groundtruthtelemetry/DetectTermination.m` |
| `HealthMonitor.Type` | 5 | `+estimation/RunFilter.m` |
| `IMU.Accelerometer_Z_mps2` | 1 | `+preprocessing/RunPreprocessingTests.m` |
| `IMU.Accelerometer_mps2` | 6 | `+sensorsimulation/WriteSensorTelemetry.m`, `production/WriteIdealSensorTelemetry.m` |
| `IMU.Available` | 1 | `+sensorsimulation/WriteSensorTelemetry.m` |
| `IMU.Gyroscope_radps` | 6 | `+sensorsimulation/WriteSensorTelemetry.m`, `production/WriteIdealSensorTelemetry.m` |
| `IMU.Time_s` | 3 | `+preprocessing/RunPreprocessingTests.m`, `+sensorsimulation/WriteSensorTelemetry.m`, `production/WriteIdealSensorTelemetry.m` |
| `Imu.AccelerometerX_mps2` | 1 | `+preprocessing/RunPreprocessingStressTests.m` |
| `Imu.AccelerometerY_mps2` | 1 | `+preprocessing/RunPreprocessingStressTests.m` |
| `Imu.Accelerometer_Z_mps2` | 1 | `+preprocessing/RunPreprocessingStressTests.m` |
| `Imu.GyroscopeZ_radps` | 1 | `+preprocessing/RunPreprocessingStressTests.m` |
| `InitialIMU.Accel_mps2` | 1 | `+estimation/RunFilter.m` |
| `InitialIMU.Gyro_radps` | 1 | `+estimation/RunFilter.m` |
| `Innovations.NIS` | 1 | `+estimation/CalculateNISPerType.m` |
| `Innovations.NISNegativeFlag` | 1 | `+estimation/CalculateNISPerType.m` |
| `Innovations.Outcome` | 1 | `+estimation/CalculateNISPerType.m` |
| `Innovations.SRCond` | 1 | `+estimation/CalculateNISPerType.m` |
| `Innovations.Type` | 1 | `+estimation/CalculateNISPerType.m` |
| `Integrity.Weights` | 1 | `+estimation/CalculateIntegrityIndex.m` |
| `IntegrityEKF.Time_s` | 4 | `+estimation/BuildInvestigationEvents.m` |
| `JavaFile.getCanonicalPath` | 1 | `+preprocessing/PreprocessRun.m` |
| `JavaFile.isAbsolute` | 1 | `+preprocessing/PreprocessRun.m` |
| `L.Column` | 1 | `+resilience/RunResilienceTests.m` |
| `L.Row` | 1 | `+resilience/RunResilienceTests.m` |
| `M.Branches` | 2 | `+resilience/RunResilienceMonteCarlo.m`, `+resilience/RunResilienceTests.m` |
| `M.Mode` | 1 | `+resilience/RunResilienceTests.m` |
| `M.Type` | 6 | `+estimation/MonitorUpdate.m`, `+estimation/SensorHealthMonitor.m` |
| `MC.Seeds` | 2 | `+resilience/RunExperiment.m`, `+resilience/RunResilienceMonteCarlo.m` |
| `MCResult.TrialResults` | 1 | `+resilience/RunResilienceTests.m` |
| `MD.digest` | 2 | `+resilience/PrepareBranchSource.m`, `+resilience/RunResilienceTests.m` |
| `MD.update` | 2 | `+resilience/PrepareBranchSource.m`, `+resilience/RunResilienceTests.m` |
| `Magnetometer.Available` | 1 | `+sensorsimulation/WriteSensorTelemetry.m` |
| `Magnetometer.MagneticFieldBody_uT` | 6 | `+sensorsimulation/WriteSensorTelemetry.m`, `production/WriteIdealSensorTelemetry.m` |
| `Magnetometer.NoiseSigma_uT` | 3 | `+estimation/EstimationConfig.m`, `+resilience/ResilienceConfig.m` |
| `Magnetometer.Time_s` | 2 | `+sensorsimulation/WriteSensorTelemetry.m`, `production/WriteIdealSensorTelemetry.m` |
| `MessageDigest.getInstance` | 3 | `+resilience/PrepareBranchSource.m`, `+resilience/RunResilienceTests.m`, `production/BuildGenerationConfig.m` |
| `Metrics.NEESProtected` | 1 | `+estimation/CalculateEstimationMetrics.m` |
| `Modes.Mode` | 1 | `+resilience/AnalyzeRecovery.m` |
| `Modes.Time_s` | 2 | `+resilience/AnalyzeRecovery.m`, `+resilience/ExperimentDiagnosticsView.m` |
| `NoiseConfig.RandomSeed` | 1 | `production/BuildGenerationConfig.m` |
| `NoiseModels.QHandle` | 1 | `+estimation/RunFilter.m` |
| `NoisyAirData.DynamicPressure_Pa` | 1 | `+sensorsimulation/SimulateAirspeed.m` |
| `NoisyAirData.Time_s` | 1 | `+sensorsimulation/SimulateAirspeed.m` |
| `NoisyAirData.TrueAirspeed_mps` | 1 | `+sensorsimulation/SimulateAirspeed.m` |
| `NoisyGNSS.Altitude_m` | 1 | `+sensorsimulation/SimulateGNSS.m` |
| `NoisyGNSS.Latitude_rad` | 1 | `+sensorsimulation/SimulateGNSS.m` |
| `NoisyGNSS.Longitude_rad` | 1 | `+sensorsimulation/SimulateGNSS.m` |
| `NoisyIMU.Time_s` | 1 | `+sensorsimulation/SimulateIMU.m` |
| `NoisyMagnetometer.Time_s` | 1 | `+sensorsimulation/SimulateMagnetometer.m` |
| `O.PositionRMSE_m` | 2 | `+resilience/ExperimentResultsView.m`, `+resilience/RunResilienceTests.m` |
| `O.VelocityRMSE_mps` | 2 | `+resilience/ExperimentResultsView.m`, `+resilience/RunResilienceTests.m` |
| `Options.ApproveUnregistered` | 1 | `+preprocessing/PreprocessRun.m` |
| `Options.Config` | 1 | `RunFullPipeline.m` |
| `Options.RunDirectory` | 1 | `+preprocessing/PreprocessRun.m` |
| `Options.TestFailureInjection` | 1 | `+preprocessing/PreprocessRun.m` |
| `Overall.VelocityRMSE_mps` | 1 | `+resilience/RunResilienceTests.m` |
| `P.Axes` | 2 | `+resilience/PrepareBranchSource.m` |
| `P.Magnitude` | 3 | `+resilience/PrepareBranchSource.m` |
| `Params.B_NED_fixed` | 1 | `+estimation/MeasurementModel.m` |
| `Params.Magnitude` | 1 | `+resilience/ValidateExperimentConfig.m` |
| `Pattern.Windows` | 2 | `+estimation/BuildInvestigationEvents.m`, `+estimation/DetectModelMismatch.m` |
| `Position.Altitude_m` | 7 | `+estimation/EvaluateAgainstGroundTruth.m`, `+groundtruthtelemetry/DetectTermination.m`, `+resilience/GetResilienceExport.m` |
| `Position.CoveredFraction` | 1 | `ValidationLab/RunMonteCarlo.m` |
| `Position.Latitude_rad` | 6 | `+estimation/EvaluateAgainstGroundTruth.m`, `+groundtruthtelemetry/DetectTermination.m`, `+resilience/GetResilienceExport.m` |
| `Position.Longitude_rad` | 6 | `+estimation/EvaluateAgainstGroundTruth.m`, `+groundtruthtelemetry/DetectTermination.m`, `+resilience/GetResilienceExport.m` |
| `Position.PerAxisFraction` | 1 | `ValidationLab/RunMonteCarlo.m` |
| `Previous.Results` | 6 | `+preprocessing/RunPreprocessingStressTests.m` |
| `Prior.sigma_rad` | 1 | `+estimation/InitializeState.m` |
| `Problem.Objective` | 2 | `+dynamics/TrimState.m` |
| `Proc.Accelerometer_Z_mps2` | 2 | `+preprocessing/RunPreprocessingStressTests.m`, `+preprocessing/RunPreprocessingTests.m` |
| `Proc.MeasurementValid` | 1 | `+preprocessing/RunPreprocessingTests.m` |
| `Proc.Outages` | 2 | `+preprocessing/RunPreprocessingTests.m` |
| `Proc.RowValid` | 1 | `+preprocessing/RunPreprocessingTests.m` |
| `Proc.Segments` | 9 | `+preprocessing/RunPreprocessingTests.m` |
| `R.BranchSummaries` | 1 | `+resilience/ResilienceGUI.m` |
| `RawExtras.AltitudeAGL_m` | 2 | `+groundtruthtelemetry/ConvertGroundTruthState.m`, `+groundtruthtelemetry/DetectTermination.m` |
| `Ref.SegmentID` | 1 | `+preprocessing/BuildAlignedSensorData.m` |
| `Ref.SourceRowIdx` | 1 | `+preprocessing/BuildAlignedSensorData.m` |
| `Ref.Time_s` | 1 | `+preprocessing/BuildAlignedSensorData.m` |
| `Registry.Runs` | 5 | `+estimation/DiscoverRuns.m`, `+preprocessing/RunPreprocessingTests.m`, `production/RegisterProductionRun.m` |
| `RemoveEventButton.ButtonPushedFcn` | 1 | `+resilience/RunResilienceTests.m` |
| `ResilienceConfig.Presets` | 1 | `+resilience/RunExperiment.m` |
| `Result.RealizedEvents` | 2 | `+resilience/PrepareBranchSource.m` |
| `Row.NEES` | 1 | `+resilience/RunResilienceMonteCarlo.m` |
| `Row.NEESAtCheckpoints` | 1 | `ValidationLab/RunMonteCarlo.m` |
| `Row.Time_s` | 1 | `+resilience/RunResilienceMonteCarlo.m` |
| `RunConfig.InitFile` | 1 | `+groundtruthtelemetry/BuildJSBSimScript.m` |
| `RunLogEKF.Events` | 1 | `+estimation/BuildInvestigationEvents.m` |
| `RunLogUKF.Events` | 1 | `+estimation/BuildInvestigationEvents.m` |
| `RunMetadata.json` | 1 | `production/GenerateProductionRun.m` |
| `S.Accelerometer_X_mps2` | 2 | `+estimation/BuildMeasurementTimeline.m` |
| `S.Accelerometer_Y_mps2` | 2 | `+estimation/BuildMeasurementTimeline.m` |
| `S.Accelerometer_Z_mps2` | 2 | `+estimation/BuildMeasurementTimeline.m` |
| `S.Altitude_m` | 1 | `+estimation/BuildMeasurementTimeline.m` |
| `S.Available` | 2 | `+resilience/RunExperiment.m`, `+resilience/RunResilienceTests.m` |
| `S.DynamicPressure_Pa` | 1 | `+estimation/BuildMeasurementTimeline.m` |
| `S.Gyroscope_X_radps` | 2 | `+estimation/BuildMeasurementTimeline.m` |
| `S.Gyroscope_Y_radps` | 2 | `+estimation/BuildMeasurementTimeline.m` |
| `S.Gyroscope_Z_radps` | 2 | `+estimation/BuildMeasurementTimeline.m` |
| `S.Latitude_rad` | 1 | `+estimation/BuildMeasurementTimeline.m` |
| `S.Longitude_rad` | 1 | `+estimation/BuildMeasurementTimeline.m` |
| `S.MagneticFieldBody_X_T` | 1 | `+estimation/BuildMeasurementTimeline.m` |
| `S.MagneticFieldBody_Y_T` | 1 | `+estimation/BuildMeasurementTimeline.m` |
| `S.MagneticFieldBody_Z_T` | 1 | `+estimation/BuildMeasurementTimeline.m` |
| `S.SegmentID` | 5 | `+estimation/BuildMeasurementTimeline.m` |
| `S.SourceRowIdx` | 5 | `+estimation/BuildMeasurementTimeline.m` |
| `S.Time_s` | 7 | `+estimation/BuildMeasurementTimeline.m`, `+resilience/RunExperiment.m`, `+resilience/RunResilienceTests.m` |
| `S.TrueAirspeed_mps` | 1 | `+estimation/BuildMeasurementTimeline.m` |
| `S.Velocity_Down_mps` | 1 | `+estimation/BuildMeasurementTimeline.m` |
| `S.Velocity_East_mps` | 1 | `+estimation/BuildMeasurementTimeline.m` |
| `S.Velocity_North_mps` | 1 | `+estimation/BuildMeasurementTimeline.m` |
| `S1.Events` | 3 | `+resilience/RunResilienceTests.m` |
| `S2.Events` | 1 | `+resilience/RunResilienceTests.m` |
| `S3.Events` | 1 | `+resilience/RunResilienceTests.m` |
| `SA.Time_s` | 1 | `+resilience/RunResilienceTests.m` |
| `SB.Time_s` | 1 | `+resilience/RunResilienceTests.m` |
| `Scenario.ID` | 1 | `+groundtruthtelemetry/BuildJSBSimRun.m` |
| `Sched.Events` | 6 | `+resilience/RunResilienceTests.m` |
| `Schedule.Events` | 7 | `+resilience/AnalyzeBranch.m`, `+resilience/AnalyzeRecovery.m`, `+resilience/BuildEventSchedule.m` |
| `SearchEvidence.Windows` | 2 | `+estimation/InitializeState.m` |
| `Sensor.Time_s` | 1 | `production/WriteIdealSensorTelemetry.m` |
| `SensorDataContracts.RateFallback_Hz` | 2 | `+preprocessing/ProcessSensorTimestamps.m` |
| `SensorNoiseConfig.m` | 2 | `+resilience/ResilienceConfig.m` |
| `Series.PositionError3D_m` | 1 | `+resilience/RunResilienceTests.m` |
| `Smoothing.CovDiag` | 6 | `+estimation/CalculateConfidence.m`, `+estimation/RunSmoothing.m` |
| `Smoothing.CovFull` | 3 | `+estimation/RunSmoothing.m` |
| `Smoothing.Revision` | 5 | `+estimation/RunSmoothing.m` |
| `Smoothing.RevisionNorm` | 1 | `+estimation/BuildEstimationReport.m` |
| `Smoothing.State` | 3 | `+estimation/RunSmoothing.m` |
| `SmoothingEKF.RevisionNorm` | 2 | `+estimation/BuildInvestigationEvents.m` |
| `SmoothingEKF.Time_s` | 2 | `+estimation/BuildInvestigationEvents.m` |
| `SourceMode.ValueChangedFcn` | 1 | `+resilience/RunResilienceTests.m` |
| `Src.RowValid` | 1 | `+preprocessing/RunPreprocessingStressTests.m` |
| `State.AngularRatesBody` | 5 | `+dynamics/AerodynamicForces.m`, `+dynamics/AerodynamicMoments.m`, `+dynamics/StateDerivatives.m` |
| `State.EulerAngles` | 10 | `+dynamics/ForcesAndMoments.m`, `+dynamics/StateDerivatives.m`, `+dynamics/TrimState.m` |
| `State.GNSSVelocityBiasPriorSigma_mps` | 2 | `+estimation/InitializeState.m` |
| `State.VelocityBody` | 7 | `+dynamics/PropulsionModel.m`, `+dynamics/StateDerivatives.m`, `+dynamics/TrimState.m` |
| `StateDot.Quaternion` | 1 | `+dynamics/TrimState.m` |
| `Stream.Accelerometer_Z_mps2` | 2 | `+preprocessing/RunPreprocessingStressTests.m` |
| `Stream.Available` | 3 | `+preprocessing/BuildAlignedSensorData.m`, `+preprocessing/RunPreprocessingTests.m` |
| `Stream.Channels` | 3 | `+preprocessing/RunPreprocessingTests.m` |
| `Stream.Data` | 22 | `+resilience/PrepareBranchSource.m`, `+resilience/RunExperiment.m` |
| `Stream.MeasurementValid` | 1 | `+preprocessing/BuildAlignedSensorData.m` |
| `Stream.SegmentID` | 1 | `+estimation/BuildInputProvenance.m` |
| `Stream.Segments` | 2 | `+preprocessing/DetectSensorOutliers.m` |
| `Stream.SourceRowIdx` | 4 | `+estimation/BuildInputProvenance.m`, `+estimation/ValidatePreprocessedRun.m`, `+preprocessing/BuildAlignedSensorData.m` |
| `Stream.SourceSampleRate_Hz` | 1 | `+preprocessing/ProcessSensorTimestamps.m` |
| `Stream.SourceTime_s` | 1 | `+estimation/BuildInputProvenance.m` |
| `Stream.Time_s` | 1 | `+preprocessing/BuildAlignedSensorData.m` |
| `StreamTimes.GNSS` | 2 | `+resilience/BuildEventSchedule.m`, `+resilience/RunExperiment.m` |
| `StreamTimes.IMU` | 1 | `+resilience/BuildEventSchedule.m` |
| `StreamTimes.Magnetometer` | 1 | `+resilience/BuildEventSchedule.m` |
| `Summary.Results` | 1 | `+resilience/RunResilienceTests.m` |
| `T.Branches` | 1 | `+resilience/RunResilienceMonteCarlo.m` |
| `TableData.SourceRowIdx` | 1 | `+preprocessing/ExportPreprocessedData.m` |
| `Text.Value` | 2 | `+resilience/RunResilienceTests.m` |
| `Timeline.Time_s` | 9 | `+flightscenario/BuildControlSchedule.m`, `+groundtruthtelemetry/BuildJSBSimRun.m`, `+groundtruthtelemetry/BuildJSBSimScript.m` |
| `Truth.Euler_rad` | 8 | `+estimation/CalculateEstimationMetrics.m`, `+estimation/EvaluateAgainstGroundTruth.m` |
| `Truth.Quaternion` | 2 | `+estimation/CalculateEstimationMetrics.m`, `+estimation/EvaluateAgainstGroundTruth.m` |
| `Truth.VelocityNED_mps` | 1 | `+estimation/EvaluateAgainstGroundTruth.m` |
| `U.CorrectionNorm` | 2 | `+estimation/ExportEstimationResults.m`, `+estimation/RunFilter.m` |
| `U.Innovation` | 2 | `+estimation/ExportEstimationResults.m`, `+estimation/RunFilter.m` |
| `U.NIS` | 2 | `+estimation/ExportEstimationResults.m`, `+estimation/RunFilter.m` |
| `U.NISNegativeFlag` | 2 | `+estimation/RunFilter.m` |
| `U.Outcome` | 1 | `+estimation/RunFilter.m` |
| `U.SDiag` | 2 | `+estimation/ExportEstimationResults.m`, `+estimation/RunFilter.m` |
| `U.SFull` | 1 | `+estimation/RunFilter.m` |
| `U.SRCond` | 1 | `+estimation/RunFilter.m` |
| `U.SegmentID` | 2 | `+estimation/ExportEstimationResults.m`, `+estimation/RunFilter.m` |
| `U.SourceRowIdx` | 3 | `+estimation/ExportEstimationResults.m`, `+estimation/RunFilter.m` |
| `U.StateBefore` | 1 | `+estimation/RunFilter.m` |
| `U.Time_s` | 3 | `+estimation/ExportEstimationResults.m`, `+estimation/RunFilter.m`, `RunFullPipeline.m` |
| `U.TraceChange` | 2 | `+estimation/ExportEstimationResults.m`, `+estimation/RunFilter.m` |
| `U.Type` | 2 | `+estimation/ExportEstimationResults.m`, `+estimation/RunFilter.m` |
| `U.Valid` | 1 | `RunFullPipeline.m` |
| `U.Z` | 2 | `+estimation/ExportEstimationResults.m`, `+estimation/RunFilter.m` |
| `U.ZPredicted` | 2 | `+estimation/ExportEstimationResults.m`, `+estimation/RunFilter.m` |
| `UKF.NIS` | 1 | `RunFullPipeline.m` |
| `UKF.Time_s` | 1 | `RunFullPipeline.m` |
| `Updates.CorrectionNorm` | 1 | `+estimation/CalculateSensorContribution.m` |
| `Updates.Innovation` | 2 | `+estimation/BuildInvestigationEvents.m`, `+estimation/DetectModelMismatch.m` |
| `Updates.NIS` | 6 | `+estimation/BuildInvestigationEvents.m`, `+estimation/CalculateIntegrityIndex.m`, `+estimation/CalculateSensorContribution.m` |
| `Updates.Outcome` | 6 | `+estimation/CalculateSensorContribution.m`, `+resilience/AnalyzeRecovery.m`, `+resilience/MonitorNavigationModes.m` |
| `Updates.SDiag` | 1 | `+estimation/DetectModelMismatch.m` |
| `Updates.SourceRowIdx` | 3 | `+estimation/BuildInvestigationEvents.m`, `+estimation/CalculateSensorContribution.m`, `+estimation/DetectModelMismatch.m` |
| `Updates.Time_s` | 7 | `+estimation/BuildInvestigationEvents.m`, `+estimation/CalculateSensorContribution.m`, `+estimation/DetectModelMismatch.m` |
| `Updates.TraceChange` | 1 | `+estimation/CalculateSensorContribution.m` |
| `Updates.Type` | 2 | `+resilience/AnalyzeRecovery.m`, `+resilience/MonitorNavigationModes.m` |
| `Validation.Issues` | 1 | `+estimation/InspectRun.m` |
| `Validation.Warnings` | 1 | `+estimation/InspectRun.m` |
| `W.Quaternion` | 1 | `+dynamics/TrimState.m` |
| `Wind.Time_s` | 1 | `+groundtruthtelemetry/BuildJSBSimScript.m` |
| `codetools.requiredFilesAndProducts` | 2 | `+preprocessing/RunPreprocessingTests.m` |
| `containers.Map` | 7 | `+estimation/MagneticReferenceNED.m`, `+preprocessing/RunPreprocessingTests.m`, `+resilience/ResiliencePlots.m` |
| `io.File` | 4 | `+preprocessing/PreprocessRun.m` |
| `lang.makeValidName` | 4 | `+groundtruthtelemetry/ConvertGroundTruthState.m`, `+resilience/PrepareBranchSource.m`, `production/BuildGenerationConfig.m` |
| `p.WaitForExit` | 1 | `+preprocessing/RunPreprocessingStressTests.m` |
<!-- END GENERATED: dependency-graph -->
