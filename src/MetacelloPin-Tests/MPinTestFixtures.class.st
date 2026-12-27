"
I hold the SHAs and baseline sources shared by the MetacelloPin tests.
"
Class {
	#name : #MPinTestFixtures,
	#superclass : #Object,
	#category : #'MetacelloPin-Tests'
}

{ #category : #fixtures }
MPinTestFixtures class >> baselineBody [

	^ 'baseline: spec
	<baseline>
	spec for: #common do: [
		spec baseline: ''AWS'' with: [
			spec repository: ''github://newapplesho/aws-sdk-smalltalk/src'' ].
		spec baseline: ''NeoYAML'' with: [
			spec repository: ''github://newapplesho/NeoYAML:v0.1.5/src'' ].
		spec baseline: ''DuckDB'' with: [
			spec repository: ''github://newapplesho/duckdb-smalltalk:' , self shaC
	  , '/src'' ].
		spec package: ''Twilio-Core'' with: [
			spec repository: ''gitlab://newapplesho/twilio-smalltalk:main/src'' ].
		spec package: ''Sample-Core'' ]'
]

{ #category : #fixtures }
MPinTestFixtures class >> awsBaseline [

	^ self tonelClassNamed: 'BaselineOfAWS' body: 'baseline: spec [
	spec baseline: ''GoogleCloud'' with: [
		spec repository: ''github://newapplesho/google-cloud-smalltalk:v0.0.8/src'' ].
	spec baseline: ''NeoYAML'' with: [
		spec repository: ''github://newapplesho/NeoYAML:main/src'' ]'
]

{ #category : #fixtures }
MPinTestFixtures class >> emptyBaseline [
	"A baseline that can be read and asks for nothing."

	^ self tonelClassNamed: 'BaselineOfEmpty' body: 'baseline: spec [
	<baseline>'
]

{ #category : #fixtures }
MPinTestFixtures class >> lockResolver [
	"The stubResolver plus the baseline of AWS, which needs GoogleCloud and NeoYAML."

	^ self stubResolver
		  at: 'newapplesho/google-cloud-smalltalk@v0.0.8' sha: self shaC;
		  at: 'newapplesho/NeoYAML@main' sha: self shaA;
		  baselineNamed: 'AWS' source: self awsBaseline;
		  yourself
]

{ #category : #fixtures }
MPinTestFixtures class >> shaA [

	^ 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
]

{ #category : #fixtures }
MPinTestFixtures class >> shaB [

	^ 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb'
]

{ #category : #fixtures }
MPinTestFixtures class >> shaC [

	^ 'cccccccccccccccccccccccccccccccccccccccc'
]

{ #category : #fixtures }
MPinTestFixtures class >> pinnedBaselineBody [
	"After pin: NeoYAML at tag v0.1.5, AWS at branch main, DuckDB at a SHA with no ref
	comment."

	^ 'baseline: spec
	<baseline>
	spec for: #common do: [
		spec baseline: ''NeoYAML'' with: [
			spec repository: ''github://newapplesho/NeoYAML:' , self shaA , '/src'' "v0.1.5" ].
		spec baseline: ''AWS'' with: [
			spec repository: ''github://newapplesho/aws-sdk-smalltalk:' , self shaB
	  , '/src'' "main" ].
		spec baseline: ''DuckDB'' with: [
			spec repository: ''github://newapplesho/duckdb-smalltalk:' , self shaC
	  , '/src'' ] ]'
]

{ #category : #fixtures }
MPinTestFixtures class >> shaD [

	^ 'dddddddddddddddddddddddddddddddddddddddd'
]

{ #category : #fixtures }
MPinTestFixtures class >> updateResolver [
	"NeoYAML has the newer tags v0.2.0 and v0.10.0 and a few non-version tags; AWS's main
	has moved to shaC."

	^ MPinStubResolver new
		  project: 'newapplesho/NeoYAML' tags: {
				  ('v0.1.4' -> self shaD).
				  ('v0.1.5' -> self shaA).
				  ('v0.2.0' -> self shaB).
				  ('v0.10.0' -> self shaC).
				  ('v1.0.0-rc1' -> self shaD).
				  ('nightly' -> self shaD) };
		  at: 'newapplesho/NeoYAML@v0.2.0' sha: self shaB;
		  at: 'newapplesho/aws-sdk-smalltalk@main' sha: self shaC;
		  yourself
]

{ #category : #fixtures }
MPinTestFixtures class >> stubResolver [

	^ MPinStubResolver new
		  at: 'newapplesho/aws-sdk-smalltalk@HEAD' sha: self shaA;
		  at: 'newapplesho/NeoYAML@v0.1.5' sha: self shaB;
		  yourself
]

{ #category : #fixtures }
MPinTestFixtures class >> tonelClassNamed: aClassName body: aMethodSource [

	^ 'Class {
	#name : #' , aClassName , ',
	#superclass : #BaselineOf,
	#category : #' , aClassName , '
}

{ #category : #baselines }
' , aClassName , ' >> ' , aMethodSource , '
]
'
]

{ #category : #fixtures }
MPinTestFixtures class >> pinnedTonelSample [

	^ self tonelSampleWith: self pinnedBaselineBody
]

{ #category : #fixtures }
MPinTestFixtures class >> tonelSample [

	^ self tonelSampleWith: self baselineBody
]

{ #category : #fixtures }
MPinTestFixtures class >> tonelSampleWith: aMethodSource [

	| lines |
	lines := aMethodSource lines.
	^ self
		  tonelClassNamed: 'BaselineOfSample'
		  body: lines first , ' [' , String lf , (String lf join: lines allButFirst)
]
