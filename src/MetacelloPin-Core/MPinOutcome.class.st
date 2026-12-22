"
I am what a command found out about or did to an `MPinOccurrence`: `status` is the word in
brackets in a report, and `note` the text below it. My subclasses are `MPinCheckOutcome`
(outdated), `MPinChangeOutcome` (pin and update) and `MPinFailureOutcome`.
"
Class {
	#name : #MPinOutcome,
	#superclass : #Object,
	#category : #'MetacelloPin-Core-Pinning'
}

{ #category : #testing }
MPinOutcome >> isChange [

	^ false
]

{ #category : #testing }
MPinOutcome >> isFailure [

	^ false
]

{ #category : #accessing }
MPinOutcome >> note [

	self subclassResponsibility
]

{ #category : #accessing }
MPinOutcome >> status [

	self subclassResponsibility
]

{ #category : #accessing }
MPinOutcome >> updates [
	"Answer the MPinUpdates the reference can move to, newest first."

	^ #(  )
]
