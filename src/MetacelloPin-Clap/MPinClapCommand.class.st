"
I am the `metacello-pin` entry point on Pharo 14 and later. These versions send every
command line to Clap, Pharo's command line framework, instead of to `CommandLineHandler`
subclasses. I hand the arguments to `MPinCommand`.
"
Class {
	#name : #MPinClapCommand,
	#superclass : #ClapPharoApplication,
	#category : #'MetacelloPin-Clap'
}

{ #category : #'command line' }
MPinClapCommand class >> commandSpecification [

	<commandline>
	^ (ClapCommandSpec id: #'metacello-pin')
		  description: 'Pin Metacello baseline dependencies to commit SHAs';
		  commandClass: self;
		  addHelp;
		  addPositional: #words spec: [ :positional |
				  positional
					  description:
						  'check, pin, lock, outdated, update or help, then the directory (default: src)';
					  multiple: true;
					  defaultValue: [ :match | #(  ) ] ];
		  addFlagWithPositional: #output description: 'File written by lock';
		  addFlagWithPositional: #package
		  description: 'Baseline that update moves, as Name or Name@ref';
		  yourself
]

{ #category : #accessing }
MPinClapCommand >> arguments [

	| result |
	result := OrderedCollection withAll: (self positional: #words).
	(self hasFlag: #output) ifTrue: [
		result add: '--output=' , (self positional: #output) ].
	(self hasFlag: #package) ifTrue: [
		result add: '--package=' , (self positional: #package) ].
	^ result
]

{ #category : #execution }
MPinClapCommand >> execute [

	(MPinCommand arguments: self arguments stdout: self context stdout) run
		ifNil: [ self exitSuccess ]
		ifNotNil: [ :message | self exitFailure: message ]
]
