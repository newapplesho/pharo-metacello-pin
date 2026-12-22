"
I say that `pin` or `update` gave a reference another commit.
"
Class {
	#name : #MPinChangeOutcome,
	#superclass : #MPinOutcome,
	#instVars : [
		'status',
		'note'
	],
	#category : #'MetacelloPin-Core-Pinning'
}

{ #category : #'instance creation' }
MPinChangeOutcome class >> status: aString note: anotherString [

	^ self new
		  setStatus: aString note: anotherString;
		  yourself
]

{ #category : #testing }
MPinChangeOutcome >> isChange [

	^ true
]

{ #category : #accessing }
MPinChangeOutcome >> note [

	^ note
]

{ #category : #initialization }
MPinChangeOutcome >> setStatus: aString note: anotherString [

	status := aString.
	note := anotherString
]

{ #category : #accessing }
MPinChangeOutcome >> status [

	^ status
]
