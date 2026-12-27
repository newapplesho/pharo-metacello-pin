"
I load metacello-pin. Groups: Core (everything but the GUI and the tests), GUI, Tests,
and default (all of them).
On Pharo 14 and 15, Core also loads MetacelloPin-Clap, the command line entry point for
Clap (the command line framework of Pharo 14 and later).
"
Class {
	#name : #BaselineOfMetacelloPin,
	#superclass : #BaselineOf,
	#category : #BaselineOfMetacelloPin
}

{ #category : #baselines }
BaselineOfMetacelloPin >> baseline: spec [

	<baseline>
	spec for: #common do: [
			spec
				package: 'MetacelloPin-Core';
				package: 'MetacelloPin-GitHub' with: [ spec requires: #( 'MetacelloPin-Core' ) ];
				package: 'MetacelloPin-Lock' with: [ spec requires: #( 'MetacelloPin-Core' ) ];
				package: 'MetacelloPin-CLI' with: [ spec requires: #( 'MetacelloPin-Lock' ) ];
				package: 'MetacelloPin-GUI' with: [ spec requires: #( 'MetacelloPin-Lock' ) ];
				package: 'MetacelloPin-Tests'
				with: [ spec requires: #( 'MetacelloPin-GitHub' 'MetacelloPin-CLI' 'MetacelloPin-GUI' ) ].
			spec
				group: 'Core'
				with: #( 'MetacelloPin-Core' 'MetacelloPin-GitHub' 'MetacelloPin-Lock' 'MetacelloPin-CLI' );
				group: 'GUI' with: #( 'Core' 'MetacelloPin-GUI' );
				group: 'Tests' with: #( 'GUI' 'MetacelloPin-Tests' );
				group: 'default' with: #( 'GUI' 'Tests' ) ].
	spec
		for: #( #'pharo14.x' #'pharo15.x' )
		do: [ "Pharo 14 and later hand every command line to Clap, hence the Clap command.
			Add the attribute of each new Pharo version here."
				spec
					package: 'MetacelloPin-Clap'
					with: [ spec requires: #( 'MetacelloPin-CLI' ) ].
				spec group: 'Core' with: #( 'MetacelloPin-Clap' ) ]
]
