"
I am the `metacello-pin` entry point on Pharo 12 and 13 and hand the arguments to
`MPinCommand`.
"
Class {
	#name : #MPinCommandLineHandler,
	#superclass : #CommandLineHandler,
	#category : #'MetacelloPin-CLI'
}

{ #category : #accessing }
MPinCommandLineHandler class >> commandName [

	^ 'metacello-pin'
]

{ #category : #accessing }
MPinCommandLineHandler class >> description [

	^ 'Pin Metacello baseline dependencies to commit SHAs'
]

{ #category : #'handler selection' }
MPinCommandLineHandler class >> priority [
	"STCommandLineHandler also claims arguments ending in .st, such as the --output file;
	the higher priority beats it. Pharo asks me only when the command line starts with my
	command name."

	^ 1
]

{ #category : #activation }
MPinCommandLineHandler >> activate [

	| command |
	command := MPinCommand arguments: self commandLine arguments stdout: self stdout.
	command run ifNotNil: [ :message | ^ self exitFailure: message ].
	command shouldSaveImage ifTrue: [ ^ Smalltalk snapshot: true andQuit: true ].
	self exitSuccess
]
