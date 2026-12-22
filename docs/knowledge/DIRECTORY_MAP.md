# Source inventory

[Runtime and archive directories](BLOCK12_CLOSURE.md#storage-and-reproducibility) are distinct from this generated MATLAB source inventory.

<!-- BEGIN GENERATED: inventory -->
### `(root)` (17 files, 6666 lines)

| File | Kind | Lines | Functions / classes |
|---|---|---|---|
| `RunFullPipeline.m` | function | 1610 | `RunFullPipeline`, `askEstimatorSelection`, `askGenerationConfig`, `askInt`, `askPercent`, `askResilienceMCConfig`, `askSeedList`, `askString` (+59 more) |
| `VYOMAYAN.m` | function | 431 | `VYOMAYAN`, `b`, `cancel`, `changeMode`, `chart`, `clearAll`, `collapse`, `disposeApp` (+34 more) |
| `ValidationLab/BuildValidationRun.m` | function | 190 | `BuildValidationRun`, `addField`, `addGeodeticNoise`, `checkPair`, `findAirNoise`, `writeJson` |
| `ValidationLab/GenerateAnalyticGroundTruth.m` | function | 169 | `GenerateAnalyticGroundTruth` |
| `ValidationLab/RunMonteCarlo.m` | function | 501 | `RunMonteCarlo`, `meanOrNaN`, `numOrNaN`, `ternary`, `trialLevelCI` |
| `production/ApplyScenarioSensorEvents.m` | function | 87 | `ApplyScenarioSensorEvents` |
| `production/BuildGenerationConfig.m` | function | 166 | `BuildGenerationConfig`, `revisionHashes`, `sha256File` |
| `production/CreateProductionRun.m` | function | 223 | `CreateProductionRun` |
| `production/ExecuteProductionRun.m` | function | 427 | `ExecuteProductionRun` |
| `production/FinalizeProductionRun.m` | function | 463 | `FinalizeProductionRun` |
| `production/GenerateProductionRun.m` | function | 233 | `GenerateProductionRun` |
| `production/ProductionRunConfig.m` | function | 193 | `ProductionRunConfig` |
| `production/RegisterProductionRun.m` | function | 405 | `RegisterProductionRun` |
| `production/ValidateProductionRun.m` | function | 488 | `ValidateProductionRun` |
| `production/WriteGroundTruthTelemetry.m` | function | 335 | `WriteGroundTruthTelemetry` |
| `production/WriteIdealSensorTelemetry.m` | function | 346 | `WriteIdealSensorTelemetry` |
| `production/WriteRunMetadata.m` | function | 399 | `WriteRunMetadata` |

### `config` (1 files, 114 lines)

| File | Kind | Lines | Functions / classes |
|---|---|---|---|
| `+config/AircraftConfig.m` | classdef | 114 | `AircraftConfig`(class) `getAerodynamics`, `getStruct` |

### `coordinates` (15 files, 820 lines)

| File | Kind | Lines | Functions / classes |
|---|---|---|---|
| `+coordinates/DCM2Euler.m` | function | 34 | `DCM2Euler` |
| `+coordinates/DCM2Quaternion.m` | function | 25 | `DCM2Quaternion` |
| `+coordinates/ECEF2LLA.m` | function | 174 | `ECEF2LLA` |
| `+coordinates/ECEF2NED.m` | function | 68 | `ECEF2NED` |
| `+coordinates/Euler2DCM.m` | function | 32 | `Euler2DCM` |
| `+coordinates/Euler2Quaternion.m` | function | 32 | `Euler2Quaternion` |
| `+coordinates/LLA2ECEF.m` | function | 91 | `LLA2ECEF` |
| `+coordinates/NED2ECEF.m` | function | 64 | `NED2ECEF` |
| `+coordinates/NormalizeQuaternion.m` | function | 32 | `NormalizeQuaternion` |
| `+coordinates/PropagateQuaternion.m` | function | 60 | `PropagateQuaternion` |
| `+coordinates/Quaternion2DCM.m` | function | 27 | `Quaternion2DCM` |
| `+coordinates/Quaternion2Euler.m` | function | 36 | `Quaternion2Euler` |
| `+coordinates/QuaternionDerivative.m` | function | 33 | `QuaternionDerivative` |
| `+coordinates/SkewSymmetric.m` | function | 30 | `SkewSymmetric` |
| `+coordinates/WGS84.m` | classdef | 82 | `WGS84`(class) `meridianRadius`, `primeVerticalRadius` |

### `dynamics` (11 files, 4809 lines)

| File | Kind | Lines | Functions / classes |
|---|---|---|---|
| `+dynamics/AerodynamicForces.m` | function | 400 | `AerodynamicForces`, `applyAerodynamicLimits`, `assembleAerodynamicLoads`, `clamp`, `computeAerodynamicAngles`, `computeAerodynamicCoefficients`, `computeDynamicPressure`, `defaultAerodynamicLimits` (+5 more) |
| `+dynamics/AerodynamicMoments.m` | function | 599 | `AerodynamicMoments`, `applyMomentLimits`, `clamp`, `computeAerodynamicAngles`, `computeDynamicPressure`, `computeMomentCoefficients`, `defaultMomentLimits`, `dimensionalizeMoments` (+6 more) |
| `+dynamics/AircraftDynamics6DOF.m` | function | 267 | `AircraftDynamics6DOF`, `initializeAircraftDynamicsOutput`, `runAircraftDynamics6DOF`, `validateAircraftDynamicsInputs`, `validateAircraftDynamicsOutput` |
| `+dynamics/AtmosphereModel.m` | function | 121 | `AtmosphereModel` |
| `+dynamics/ForcesAndMoments.m` | function | 382 | `ForcesAndMoments`, `assembleForcesAndMoments`, `initializeForcesAndMomentsOutput`, `runForcesAndMoments`, `validateForcesAndMomentsInputs`, `validateForcesAndMomentsOutput` |
| `+dynamics/GravityModel.m` | function | 111 | `GravityModel` |
| `+dynamics/PropulsionModel.m` | function | 725 | `PropulsionModel`, `computeAdvanceRatio`, `computeAirspeed`, `computeEngineState`, `computePropellerEfficiency`, `computePropellerState`, `computePropellerThrust`, `computePropellerTorque` (+11 more) |
| `+dynamics/RotationalDynamics.m` | function | 327 | `RotationalDynamics`, `computeAngularAcceleration`, `computeGyroscopicMoment`, `extractRotationalParameters`, `initializeRotationalOutput`, `runRotationalDynamics`, `validateRotationalInputs`, `validateRotationalOutput` |
| `+dynamics/StateDerivatives.m` | function | 378 | `StateDerivatives`, `computePositionDerivative`, `computeQuaternionDerivative`, `initializeStateDerivativeOutput`, `runStateDerivatives`, `validateStateDerivativeInputs`, `validateStateDerivativeOutput` |
| `+dynamics/TranslationalDynamics.m` | function | 335 | `TranslationalDynamics`, `computeBodyAcceleration`, `computeCoriolisAcceleration`, `computeLinearAcceleration`, `extractTranslationalParameters`, `initializeTranslationalOutput`, `runTranslationalDynamics`, `validateTranslationalInputs` (+1 more) |
| `+dynamics/TrimState.m` | function | 1164 | `TrimState`, `buildInitialGuess`, `buildOptimizationBounds`, `buildOptimizationOptions`, `buildTrimProblem`, `computeTrimConstraintResidual`, `computeTrimDiagnostics`, `decodeTrimSolution` (+7 more) |

### `estimation` (50 files, 10971 lines)

| File | Kind | Lines | Functions / classes |
|---|---|---|---|
| `+estimation/AttitudeKinematics.m` | function | 85 | `AttitudeKinematics` |
| `+estimation/BuildDiagnostics.m` | function | 61 | `BuildDiagnostics` |
| `+estimation/BuildEstimationReport.m` | function | 416 | `BuildEstimationReport`, `EvaluationSummary`, `SmoothingSummary`, `forwardSummary` |
| `+estimation/BuildInputProvenance.m` | function | 122 | `BuildInputProvenance` |
| `+estimation/BuildInvestigationEvents.m` | function | 284 | `BuildInvestigationEvents`, `makeEvent` |
| `+estimation/BuildMeasurementTimeline.m` | function | 432 | `BuildMeasurementTimeline`, `appendEvents`, `combineReasons`, `getFieldOr`, `resolveFlag`, `rowEligibility`, `summarizeStream` |
| `+estimation/BuildNoiseModels.m` | function | 238 | `BuildNoiseModels`, `buildQ` |
| `+estimation/CalculateConfidence.m` | function | 187 | `CalculateConfidence`, `contiguousIntervals` |
| `+estimation/CalculateEstimationMetrics.m` | function | 468 | `CalculateEstimationMetrics`, `navAttitudeError`, `notExecutedMetrics`, `quatConjugate`, `quatMultiply`, `wrapToPiLocal` |
| `+estimation/CalculateIntegrityIndex.m` | function | 189 | `CalculateIntegrityIndex`, `orOne` |
| `+estimation/CalculateNISPerType.m` | function | 361 | `CalculateNISPerType`, `effectiveSampleSize`, `exactMeanCI`, `meanOrNaN`, `medianOrNaN`, `twoSidedChi2P` |
| `+estimation/CalculateSensorContribution.m` | function | 133 | `CalculateSensorContribution`, `maxOrNaN`, `meanOrNaN` |
| `+estimation/ChiSquareQuantile.m` | function | 51 | `ChiSquareQuantile` |
| `+estimation/CompareEstimators.m` | function | 98 | `CompareEstimators` |
| `+estimation/ConsiderInitCrossCovariance.m` | function | 72 | `ConsiderInitCrossCovariance` |
| `+estimation/ConsiderMeasurementUpdate.m` | function | 65 | `ConsiderMeasurementUpdate` |
| `+estimation/ConsiderPostUpdate.m` | function | 34 | `ConsiderPostUpdate` |
| `+estimation/ConsiderPredict.m` | function | 133 | `ConsiderPredict`, `eulerRateMatrix` |
| `+estimation/ConvertLLA2NED.m` | function | 107 | `ConvertLLA2NED`, `curvatureRadii` |
| `+estimation/ConvertNED2LLA.m` | function | 98 | `ConvertNED2LLA`, `curvatureRadii` |
| `+estimation/CreateEKF.m` | function | 79 | `CreateEKF` |
| `+estimation/CreateUKF.m` | function | 76 | `CreateUKF` |
| `+estimation/DetectModelMismatch.m` | function | 179 | `DetectModelMismatch` |
| `+estimation/DiscoverRuns.m` | function | 153 | `DiscoverRuns` |
| `+estimation/EstimationConfig.m` | function | 478 | `EstimationConfig` |
| `+estimation/EvaluateAgainstGroundTruth.m` | function | 258 | `EvaluateAgainstGroundTruth` |
| `+estimation/ExportEstimationResults.m` | function | 476 | `ExportEstimationResults`, `countDataRows`, `sanitizeForJson`, `writeDiagnosticsCsv`, `writeEventsCsv`, `writeStateCsv` |
| `+estimation/GetEstimationReport.m` | function | 150 | `GetEstimationReport` |
| `+estimation/InitializeConsider.m` | function | 102 | `InitializeConsider` |
| `+estimation/InitializeState.m` | function | 870 | `InitializeState`, `levelingJacobian`, `levelingMap` |
| `+estimation/InspectRun.m` | function | 125 | `InspectRun` |
| `+estimation/LoadPreprocessedRun.m` | function | 275 | `LoadPreprocessedRun` |
| `+estimation/MagneticReferenceNED.m` | function | 83 | `MagneticReferenceNED` |
| `+estimation/MeasurementJacobian.m` | function | 140 | `MeasurementJacobian` |
| `+estimation/MeasurementModel.m` | function | 132 | `MeasurementModel` |
| `+estimation/MonitorUpdate.m` | function | 134 | `MonitorUpdate`, `localAction` |
| `+estimation/ProjectPaths.m` | function | 121 | `ProjectPaths` |
| `+estimation/ProtectNullSpaceCovariance.m` | function | 175 | `ProtectNullSpaceCovariance` |
| `+estimation/ProtectVerticalConsiderCovariance.m` | function | 84 | `ProtectVerticalConsiderCovariance` |
| `+estimation/RunFilter.m` | function | 970 | `RunFilter`, `fixedFieldMeas`, `resolveBinding`, `trimStruct`, `writeTraceRow` |
| `+estimation/RunSmoothing.m` | function | 216 | `RunSmoothing`, `wrapToPiLocal` |
| `+estimation/RunStateReconstruction.m` | function | 637 | `RunStateReconstruction`, `allocateEstimationID`, `applyOptionDefaults`, `emptyRunLogLike`, `getStatusOr`, `memoryInUseMB`, `notExecutedSeriesLike`, `notExecutedSmoothingLike` (+4 more) |
| `+estimation/SensorHealthMonitor.m` | function | 69 | `SensorHealthMonitor` |
| `+estimation/SlerpQuaternions.m` | function | 79 | `SlerpQuaternions` |
| `+estimation/StateDefinition.m` | function | 158 | `StateDefinition` |
| `+estimation/StateTransitionJacobian.m` | function | 151 | `StateTransitionJacobian` |
| `+estimation/StateTransitionModel.m` | function | 177 | `StateTransitionModel`, `eulerRateTransformation` |
| `+estimation/ValidateEstimationConfig.m` | function | 427 | `ValidateEstimationConfig`, `checkFiniteScalar`, `getNestedField` |
| `+estimation/ValidatePreprocessedRun.m` | function | 343 | `ValidatePreprocessedRun`, `buildResult` |
| `+estimation/WrapAngle.m` | function | 20 | `WrapAngle` |

### `flightscenario` (6 files, 2844 lines)

| File | Kind | Lines | Functions / classes |
|---|---|---|---|
| `+flightscenario/BuildControlSchedule.m` | function | 349 | `BuildControlSchedule`, `localBuildWindSchedule`, `localDisabledFailure`, `localStep` |
| `+flightscenario/BuildScenarioTimeline.m` | function | 494 | `BuildScenarioTimeline`, `localBuildEventFlag`, `localBuildPhaseTimeline`, `localValidatePhase`, `localValidateScenarioInput` |
| `+flightscenario/ScenarioConfig.m` | function | 827 | `ScenarioConfig`, `localCalmWindDefinition`, `localDefaultControlDefinition`, `localEmptyTimeWindow`, `localExtractNominalSpeed`, `localGetNestedField`, `localParseScenarioSelector`, `localTimeWindow` (+3 more) |
| `+flightscenario/SmoothControlProfile.m` | function | 271 | `SmoothControlProfile`, `localQuinticSmoothStep` |
| `+flightscenario/ValidateScenario.m` | function | 612 | `ValidateScenario`, `localRequireFields`, `localValidateEvent`, `localValidateFiniteNumericFields`, `localValidateGust`, `localValidatePhase` |
| `+flightscenario/WindProfile.m` | function | 291 | `WindProfile`, `localDisturbanceEnvelope`, `localQuinticSmoothStep` |

### `groundtruthtelemetry` (11 files, 2737 lines)

| File | Kind | Lines | Functions / classes |
|---|---|---|---|
| `+groundtruthtelemetry/BuildGroundTruthTelemetry.m` | function | 127 | `BuildGroundTruthTelemetry` |
| `+groundtruthtelemetry/BuildJSBSimInitialization.m` | function | 204 | `BuildJSBSimInitialization` |
| `+groundtruthtelemetry/BuildJSBSimOutput.m` | function | 196 | `BuildJSBSimOutput` |
| `+groundtruthtelemetry/BuildJSBSimRun.m` | function | 124 | `BuildJSBSimRun` |
| `+groundtruthtelemetry/BuildJSBSimScript.m` | function | 415 | `BuildJSBSimScript` |
| `+groundtruthtelemetry/ConvertGroundTruthState.m` | function | 461 | `ConvertGroundTruthState` |
| `+groundtruthtelemetry/DetectTermination.m` | function | 160 | `DetectTermination` |
| `+groundtruthtelemetry/GenerateGroundTruth.m` | function | 109 | `GenerateGroundTruth` |
| `+groundtruthtelemetry/RunJSBSim.m` | function | 235 | `RunJSBSim` |
| `+groundtruthtelemetry/ValidateGroundTruthState.m` | function | 377 | `ValidateGroundTruthState` |
| `+groundtruthtelemetry/ValidateGroundTruthTelemetry.m` | function | 329 | `ValidateGroundTruthTelemetry` |

### `noisemodels` (15 files, 2747 lines)

| File | Kind | Lines | Functions / classes |
|---|---|---|---|
| `+noisemodels/AirspeedNoiseModel.m` | function | 140 | `AirspeedNoiseModel` |
| `+noisemodels/ApplySensorNoise.m` | function | 438 | `ApplySensorNoise` |
| `+noisemodels/BuildSensorNoiseModels.m` | function | 78 | `BuildSensorNoiseModels` |
| `+noisemodels/DeriveStreamSeed.m` | function | 86 | `DeriveStreamSeed` |
| `+noisemodels/GNSSBiasModel.m` | function | 222 | `GNSSBiasModel` |
| `+noisemodels/GNSSNoiseModel.m` | function | 198 | `GNSSNoiseModel` |
| `+noisemodels/GenerateSensorNoise.m` | function | 157 | `GenerateSensorNoise` |
| `+noisemodels/IMUBiasModel.m` | function | 306 | `IMUBiasModel` |
| `+noisemodels/IMUNoiseModel.m` | function | 214 | `IMUNoiseModel` |
| `+noisemodels/IMUScaleFactorModel.m` | function | 175 | `IMUScaleFactorModel` |
| `+noisemodels/MagnetometerNoiseModel.m` | function | 150 | `MagnetometerNoiseModel` |
| `+noisemodels/MakeAxisStreams.m` | function | 36 | `MakeAxisStreams` |
| `+noisemodels/RandnAxes.m` | function | 36 | `RandnAxes` |
| `+noisemodels/SensorNoiseConfig.m` | function | 221 | `SensorNoiseConfig` |
| `+noisemodels/ValidateSensorNoiseConfig.m` | function | 290 | `ValidateFiniteScalar`, `ValidateNonnegativeScalar`, `ValidatePositiveScalar`, `ValidateRequiredFields`, `ValidateScalarStruct`, `ValidateSensorNoiseConfig` |

### `preprocessing` (20 files, 14994 lines)

| File | Kind | Lines | Functions / classes |
|---|---|---|---|
| `+preprocessing/BuildAlignedSensorData.m` | function | 326 | `BuildAlignedSensorData`, `alignOneStream` |
| `+preprocessing/BuildPreprocessingReport.m` | function | 371 | `BuildPreprocessingReport`, `artifactPaths`, `fallbackRates` |
| `+preprocessing/DetectSensorOutliers.m` | function | 298 | `DetectSensorOutliers`, `anyFlag`, `physicalCheck`, `startupTransientCheck`, `statisticalCheck`, `suddenChangeCheck` |
| `+preprocessing/DiscoverRuns.m` | function | 455 | `DiscoverRuns`, `applyShallowSensorPolicy`, `entryNumber`, `entryText`, `excludedEntry`, `listRunFolders` |
| `+preprocessing/ExportPreprocessedData.m` | function | 916 | `ExportPreprocessedData`, `buildMatHierarchy`, `corruptCsvForTest`, `expectedCsvColumns`, `jsonSafe`, `numericColumnsMatch`, `safeDelete`, `writeReviewCsv` |
| `+preprocessing/GetPreprocessingReport.m` | function | 184 | `GetPreprocessingReport` |
| `+preprocessing/InspectRun.m` | function | 804 | `InspectRun`, `csvCheck`, `csvFileName`, `emptyArtifacts`, `entryText`, `expectedCsvFields`, `expectedMatVariable`, `inspectArtifact` (+6 more) |
| `+preprocessing/InspectSensorQuality.m` | function | 230 | `InspectSensorQuality`, `outageRuns`, `requireProcessedFields`, `struct2array2` |
| `+preprocessing/LoadSensorData.m` | function | 632 | `LoadSensorData`, `csvFileName`, `detectMatFormat`, `dialectName`, `expectedMatVariable`, `finalizeStream`, `loadStream`, `matFileName` (+4 more) |
| `+preprocessing/NormalizeSensorSchema.m` | function | 321 | `NormalizeSensorSchema`, `extractColumn`, `sourceFieldName`, `toLogicalAvailability` |
| `+preprocessing/NormalizeSensorUnits.m` | function | 113 | `NormalizeSensorUnits` |
| `+preprocessing/PreprocessRun.m` | function | 632 | `PreprocessRun`, `allocateOutputDirectory`, `applyEligibilityGate`, `canonicalPath`, `isSameOrDescendant` |
| `+preprocessing/PreprocessingConfig.m` | function | 235 | `PreprocessingConfig` |
| `+preprocessing/ProcessSensorTimestamps.m` | function | 493 | `ProcessSensorTimestamps`, `emptySegments`, `isGapExceeded`, `resolveNominalRate` |
| `+preprocessing/ProjectPaths.m` | function | 96 | `ProjectPaths` |
| `+preprocessing/QualityFlags.m` | function | 167 | `QualityFlags`, `finding`, `stateField` |
| `+preprocessing/RunPreprocessingStressTests.m` | function | 2183 | `RunPreprocessingStressTests`, `addPerf`, `assertEqualLocal`, `categoryA`, `categoryB`, `categoryC`, `categoryD`, `categoryE` (+69 more) |
| `+preprocessing/RunPreprocessingTests.m` | function | 5870 | `ReviewListing`, `RunPreprocessingTests`, `assertApprox`, `assertErrorId`, `assertErrorIdIn`, `buildAirDataStream`, `buildDiscoveryFixture`, `buildExportFixture` (+150 more) |
| `+preprocessing/SensorDataContracts.m` | function | 229 | `SensorDataContracts`, `channelEntry`, `withCsvFile` |
| `+preprocessing/ValidatePreprocessingConfig.m` | function | 439 | `ValidatePreprocessingConfig`, `isDisabledCriterion`, `isIntegerScalar`, `isLogicalScalar`, `isNonnegFiniteScalar`, `isNonnegIntegerScalar`, `isPositiveFiniteScalar`, `isScalarStruct` (+3 more) |

### `resilience` (22 files, 13540 lines)

| File | Kind | Lines | Functions / classes |
|---|---|---|---|
| `+resilience/AnalyzeBranch.m` | function | 437 | `AnalyzeBranch`, `getSub`, `lastFiniteRow`, `maxFiniteRows`, `stateBlockMeans`, `windowMetrics` |
| `+resilience/AnalyzeRecovery.m` | function | 617 | `AnalyzeRecovery`, `accuracyEnabled`, `accuracyOutcomeDefault`, `emptyRecord`, `isGNSSServiceLoss`, `operationalEnabled`, `sustainedAccuracy`, `sustainedOperational` |
| `+resilience/BuildEventSchedule.m` | function | 352 | `BuildEventSchedule`, `channelText`, `corruptionNote`, `deriveSeed`, `periodicMask`, `semanticsText`, `windowMask`, `windowSemanticsText` |
| `+resilience/CompareBranches.m` | function | 342 | `CompareBranches`, `explainWindow`, `matchWindow`, `overallField`, `realizedWindow` |
| `+resilience/ExperimentDiagnosticsView.m` | function | 553 | `ExperimentDiagnosticsView`, `buildReport`, `getFieldOr`, `numOr`, `refreshReport`, `summarizeValue` |
| `+resilience/ExperimentResultsView.m` | function | 361 | `ExperimentResultsView`, `metricRow`, `numOr`, `openFolder`, `placeholderRow`, `setFigure` |
| `+resilience/ExportBlock12Handoff.m` | function | 245 | `ExportBlock12Handoff`, `safeSub`, `stringOrEmptyLocal`, `writeJson` |
| `+resilience/GetResilienceExport.m` | function | 218 | `GetResilienceExport`, `fallback`, `loadTruth` |
| `+resilience/LoadExperiment.m` | function | 85 | `LoadExperiment`, `defaultOutputRoot` |
| `+resilience/MonitorNavigationModes.m` | function | 409 | `MonitorNavigationModes`, `criterionMet`, `partialAiding`, `transitionReason` |
| `+resilience/PrepareBranchSource.m` | function | 1047 | `PrepareBranchSource`, `changedStreams`, `col`, `copyOneFileBytes`, `copyTreeBytes`, `corruptGNSS`, `corruptGNSSPosition`, `degradeIMU` (+13 more) |
| `+resilience/ResilienceConfig.m` | function | 267 | `ResilienceConfig`, `applyOverride`, `presetCatalog`, `presetEntry`, `setNested` |
| `+resilience/ResilienceGUI.m` | function | 840 | `ResilienceGUI`, `addEventCallback`, `applyParamsCallback`, `collectConfig`, `editCellCallback`, `loadCallback`, `onOff`, `parseEvents` (+7 more) |
| `+resilience/ResiliencePlots.m` | function | 299 | `ResiliencePlots`, `exportFig`, `safeGet`, `shadeWindows` |
| `+resilience/ResolveSourceBounds.m` | function | 86 | `ResolveSourceBounds` |
| `+resilience/RunExperiment.m` | function | 1643 | `RunExperiment`, `branchManifestView`, `branchSpec`, `buildManifest`, `comparisonManifestView`, `extractAvailability`, `getSub`, `gitRevision` (+24 more) |
| `+resilience/RunNavigationResilience.m` | function | 109 | `RunNavigationResilience` |
| `+resilience/RunResilienceMonteCarlo.m` | function | 808 | `RunResilienceMonteCarlo`, `aggregateTrials`, `compactTrials`, `describeVector`, `emptyTrials`, `fixedTimeEnsemble`, `loadNEESCheckpoints`, `runOneTrial` (+5 more) |
| `+resilience/RunResilienceTests.m` | function | 3759 | `RunResilienceTests`, `bounds`, `buildSynthRun`, `check`, `codeOnly`, `containsIssues`, `emptyResults`, `event` (+54 more) |
| `+resilience/SaveExperiment.m` | function | 114 | `SaveExperiment` |
| `+resilience/ValidateExperimentConfig.m` | function | 892 | `ValidateExperimentConfig`, `channelGroup`, `checkMagnitude`, `checkPositive`, `eventsOverlap`, `eventsOverlapWindow`, `fail`, `isGNSSDenyingForInit` (+3 more) |
| `+resilience/normalizeSensorFaultKind.m` | function | 57 | `normalizeSensorFaultKind` |

### `sensormodels` (9 files, 2554 lines)

| File | Kind | Lines | Functions / classes |
|---|---|---|---|
| `+sensormodels/BuildIdealSensorTelemetry.m` | function | 150 | `BuildIdealSensorTelemetry` |
| `+sensormodels/BuildSensorTimeline.m` | function | 181 | `BuildSensorTimeline` |
| `+sensormodels/GenerateIdealAirData.m` | function | 279 | `GenerateIdealAirData` |
| `+sensormodels/GenerateIdealGNSS.m` | function | 258 | `GenerateIdealGNSS` |
| `+sensormodels/GenerateIdealIMU.m` | function | 428 | `GenerateIdealIMU` |
| `+sensormodels/GenerateIdealMagnetometer.m` | function | 283 | `GenerateIdealMagnetometer` |
| `+sensormodels/SensorConfig.m` | function | 140 | `SensorConfig` |
| `+sensormodels/ValidateIdealSensorTelemetry.m` | function | 435 | `ValidateAirData`, `ValidateAvailability`, `ValidateGNSS`, `ValidateIMU`, `ValidateIdealSensorTelemetry`, `ValidateMagnetometer`, `ValidateSensorMetadata`, `ValidateSensorStructure` (+2 more) |
| `+sensormodels/ValidateSensorConfig.m` | function | 400 | `ValidateNonnegativeFiniteScalar`, `ValidatePositiveFiniteScalar`, `ValidateRequiredFields`, `ValidateSensorConfig`, `ValidateTextScalar` |

### `sensorsimulation` (9 files, 1879 lines)

| File | Kind | Lines | Functions / classes |
|---|---|---|---|
| `+sensorsimulation/ApplySensorSimulation.m` | function | 163 | `ApplySensorSimulation` |
| `+sensorsimulation/BuildSensorSimulation.m` | function | 85 | `BuildSensorSimulation` |
| `+sensorsimulation/SensorSimulationConfig.m` | function | 133 | `SensorSimulationConfig` |
| `+sensorsimulation/SimulateAirspeed.m` | function | 229 | `SimulateAirspeed` |
| `+sensorsimulation/SimulateGNSS.m` | function | 303 | `SimulateGNSS` |
| `+sensorsimulation/SimulateIMU.m` | function | 211 | `SimulateIMU` |
| `+sensorsimulation/SimulateMagnetometer.m` | function | 185 | `SimulateMagnetometer` |
| `+sensorsimulation/ValidateSensorSimulationInput.m` | function | 382 | `ValidateAvailability`, `ValidateMatrix3`, `ValidateRequiredFields`, `ValidateSensorSimulationInput`, `ValidateTimeAndMetadata`, `ValidateVector` |
| `+sensorsimulation/WriteSensorTelemetry.m` | function | 188 | `WriteSensorTelemetry` |

### `simulation` (56 files, 5111 lines)

| File | Kind | Lines | Functions / classes |
|---|---|---|---|
| `+simulation/AcceptanceTests.m` | function | 186 | `AcceptanceTests`, `closeAll`, `pressOrCall` |
| `+simulation/Channels.m` | function | 8 | `Channels` |
| `+simulation/CheckReplay.m` | function | 14 | `CheckReplay` |
| `+simulation/CompareTrajectories.m` | function | 18 | `CompareTrajectories` |
| `+simulation/CoreTests.m` | function | 125 | `CoreTests`, `failedDirs`, `setupOnce`, `testBranches`, `testCoordinates`, `testFailures`, `testGUI`, `testLauncher` (+5 more) |
| `+simulation/CreateExperiment.m` | function | 84 | `CreateExperiment`, `baseline` |
| `+simulation/Digest.m` | function | 20 | `Digest` |
| `+simulation/DiscoverExperiments.m` | function | 52 | `DiscoverExperiments`, `alignAppend`, `collect` |
| `+simulation/DisplayNavigation.m` | function | 5 | `DisplayNavigation` |
| `+simulation/Event.m` | function | 6 | `Event` |
| `+simulation/ExperimentCatalog.m` | function | 115 | `ExperimentCatalog`, `eventText`, `forecastText`, `head`, `lookup`, `metric`, `w` |
| `+simulation/ExperimentLibrary.m` | function | 422 | `ExperimentLibrary`, `apply`, `catalog`, `compatibilityOf`, `conventionOf`, `corruptionOf`, `details`, `displayName` (+19 more) |
| `+simulation/ExperimentName.m` | function | 36 | `ExperimentName`, `num`, `scenarioShort` |
| `+simulation/FileSHA256.m` | function | 15 | `FileSHA256` |
| `+simulation/Fingerprint.m` | function | 37 | `Fingerprint` |
| `+simulation/Flight.m` | function | 110 | `Flight`, `stringArray`, `write` |
| `+simulation/FlightView.m` | function | 24 | `FlightView`, `plate` |
| `+simulation/ForecastBranch.m` | function | 55 | `ForecastBranch` |
| `+simulation/GetSimulationExport.m` | function | 12 | `GetSimulationExport` |
| `+simulation/ImportNavigation.m` | function | 129 | `ImportNavigation`, `handoff`, `localFile`, `verifiedImport` |
| `+simulation/IntegrationTests.m` | function | 40 | `IntegrationTests` |
| `+simulation/LabControls.m` | function | 53 | `LabControls` |
| `+simulation/LabLayout.m` | function | 146 | `LabLayout`, `button`, `drop`, `grid`, `label`, `number`, `put`, `row` |
| `+simulation/LabScene.m` | function | 280 | `LabScene`, `getLock`, `layer`, `limits`, `navStatus`, `setDots`, `statusLine`, `update` |
| `+simulation/LabTiming.m` | function | 28 | `LabTiming` |
| `+simulation/LoadExperiment.m` | function | 39 | `LoadExperiment` |
| `+simulation/LocalResponse.m` | function | 28 | `LocalResponse` |
| `+simulation/NavEvents.m` | function | 61 | `NavEvents` |
| `+simulation/NavRead.m` | function | 68 | `NavRead` |
| `+simulation/NavTests.m` | function | 108 | `NavTests`, `reject`, `reserve` |
| `+simulation/NavWorkspace.m` | function | 31 | `NavWorkspace` |
| `+simulation/Navigate.m` | function | 162 | `Navigate`, `preprocess`, `stageLayout`, `stageSensors` |
| `+simulation/PhysicalEnsemble.m` | function | 38 | `PhysicalEnsemble` |
| `+simulation/PlotAnalysis.m` | function | 311 | `PlotAnalysis`, `degradationText`, `finish`, `maskTrack`, `suffix` |
| `+simulation/PredMotion.m` | function | 52 | `PredMotion`, `arc` |
| `+simulation/PredStatistics.m` | function | 74 | `PredStatistics`, `associations` |
| `+simulation/PredTests.m` | function | 168 | `PredTests`, `ensembles`, `schedules` |
| `+simulation/Preview.m` | function | 5 | `Preview` |
| `+simulation/Publish.m` | function | 97 | `Publish`, `record`, `sidecars` |
| `+simulation/RefinementTests.m` | function | 68 | `RefinementTests` |
| `+simulation/Registry.m` | function | 196 | `Registry`, `acquire`, `applyPath`, `archiveList`, `blank`, `categoryOf`, `readStore`, `regFile` (+5 more) |
| `+simulation/ReviewTests.m` | function | 61 | `ReviewTests` |
| `+simulation/RunBranch.m` | function | 114 | `RunBranch`, `compute` |
| `+simulation/RunPrediction.m` | function | 150 | `RunPrediction`, `checkPSD`, `initialRoot`, `origin`, `unscented` |
| `+simulation/RunSimulationGUI.m` | function | 721 | `RunSimulationGUI`, `analyze`, `branch`, `changeSource`, `choose`, `corruptChanged`, `corruptionRecord`, `current` (+59 more) |
| `+simulation/RunSimulationMonteCarlo.m` | function | 134 | `RunSimulationMonteCarlo`, `batch`, `scheduled` |
| `+simulation/RunSimulationTests.m` | function | 27 | `RunSimulationTests` |
| `+simulation/SafePath.m` | function | 48 | `SafePath` |
| `+simulation/Schedule.m` | function | 43 | `Schedule`, `emit` |
| `+simulation/SourceTests.m` | function | 19 | `SourceTests` |
| `+simulation/Track.m` | function | 18 | `Track` |
| `+simulation/TrimInfo.m` | function | 20 | `TrimInfo` |
| `+simulation/UsabilityTests.m` | function | 84 | `UsabilityTests` |
| `+simulation/VerifiedEquivalent.m` | function | 63 | `VerifiedEquivalent` |
| `+simulation/VerifyExperiment.m` | function | 78 | `VerifyExperiment` |
| `+simulation/Workspace.m` | function | 5 | `Workspace` |

### `vyom.ui` (21 files, 3523 lines)

| File | Kind | Lines | Functions / classes |
|---|---|---|---|
| `+vyom/+ui/catalog.m` | function | 353 | `catalog`, `declared`, `detail`, `displayOf`, `eventText`, `experiments`, `getv`, `metadata` (+7 more) |
| `+vyom/+ui/chart.m` | function | 156 | `chart`, `current`, `describe`, `fitVisible`, `pad3D`, `readAt`, `replace`, `reset` (+2 more) |
| `+vyom/+ui/configure.m` | function | 92 | `button`, `configure`, `field`, `reset`, `submit`, `toggle` |
| `+vyom/+ui/describeFields.m` | function | 21 | `describeFields` |
| `+vyom/+ui/documents.m` | function | 151 | `documents`, `escape`, `follow`, `inlineText`, `page`, `render`, `row`, `show` |
| `+vyom/+ui/faultCatalog.m` | function | 74 | `add`, `faultCatalog`, `meaning` |
| `+vyom/+ui/faultResults.m` | function | 344 | `add`, `back`, `branchName`, `chartData`, `chooseTrial`, `emptyView`, `ensemble`, `evidence` (+11 more) |
| `+vyom/+ui/flightCamera.m` | function | 57 | `attach`, `capture`, `down`, `flightCamera`, `magnify`, `move`, `orbit`, `over` (+5 more) |
| `+vyom/+ui/graphTools.m` | function | 33 | `button`, `call`, `describe`, `graphTools`, `savePlot` |
| `+vyom/+ui/lab.m` | function | 581 | `adjust`, `analysis`, `arrange`, `axesFor`, `breakReset`, `button`, `changeRef`, `compute` (+48 more) |
| `+vyom/+ui/library.m` | function | 249 | `clearFilters`, `current`, `grid`, `label`, `library`, `loadSelected`, `loadable`, `preview` (+3 more) |
| `+vyom/+ui/limitationsPage.m` | function | 102 | `grid`, `label`, `limitationsPage`, `show` |
| `+vyom/+ui/limits.m` | function | 11 | `limits` |
| `+vyom/+ui/metrics.m` | function | 41 | `metrics` |
| `+vyom/+ui/pipeline.m` | function | 34 | `pipeline` |
| `+vyom/+ui/readiness.m` | function | 15 | `readiness` |
| `+vyom/+ui/reconstruction.m` | function | 329 | `checked`, `eulerDifference`, `evaluated`, `evaluationMask`, `linesFor`, `observed`, `reconstruction`, `registered` (+7 more) |
| `+vyom/+ui/resiliencePanel.m` | function | 347 | `append`, `button`, `changeType`, `check`, `choose`, `commit`, `configure`, `dataTable` (+16 more) |
| `+vyom/+ui/sensors.m` | function | 242 | `cached`, `channel`, `checked`, `linesFor`, `number`, `raw`, `registered`, `revision` (+3 more) |
| `+vyom/+ui/simName.m` | function | 106 | `formatName`, `localPath`, `lookup`, `registry`, `simName` |
| `+vyom/+ui/telemetry.m` | function | 185 | `checked`, `linesFor`, `registered`, `stream`, `telemetry`, `truth` |
<!-- END GENERATED: inventory -->
