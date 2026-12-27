"
I say why a command could not handle a reference.
"
Class {
	#name : #MPinFailureOutcome,
	#superclass : #MPinOutcome,
	#instVars : [
		'message'
	],
	#category : #'MetacelloPin-Core-Pinning'
}

{ #category : #'instance creation' }
MPinFailureOutcome class >> message: aString [

	^ self new
		  setMessage: aString;
		  yourself
]

{ #category : #testing }
MPinFailureOutcome >> isFailure [

	^ true
]

{ #category : #accessing }
MPinFailureOutcome >> note [

	^ message
]

{ #category : #initialization }
MPinFailureOutcome >> setMessage: aString [

	message := aString
]

{ #category : #accessing }
MPinFailureOutcome >> status [

	^ 'error'
]
