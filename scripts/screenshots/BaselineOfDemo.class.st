Class {
	#name : #BaselineOfDemo,
	#superclass : #BaselineOf,
	#category : #BaselineOfDemo
}

{ #category : #baselines }
BaselineOfDemo >> baseline: spec [

	<baseline>
	spec for: #common do: [
		spec baseline: 'GoogleCloud' with: [
			spec repository: 'github://newapplesho/google-cloud-smalltalk:2edbfd56553373665b2796ddc333b43e743f8c8e/src' "v0.0.5" ].
		spec baseline: 'NeoYAML' with: [
			spec repository: 'github://newapplesho/NeoYAML:67e83f6eaacc99557c8193b6169571da0a28e045/src' "v0.1.3" ].
		spec baseline: 'NeoJSON' with: [
			spec repository: 'github://svenvc/NeoJSON:11e274dd96dc9636cab90929937b7cd09719de7c/repository' "master" ] ]
]
