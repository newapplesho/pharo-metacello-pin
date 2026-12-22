"
I pin every unpinned reference in a `spec baseline:with:` or `spec package:with:` to a commit
SHA, with the original ref (or the default branch, if there was none) in a trailing comment:

```
spec repository: 'github://owner/project:<sha>/src' ""v1.2.0""
```
"
Class {
	#name : #MPinPinner,
	#superclass : #MPinRewriter,
	#category : #'MetacelloPin-Core-Pinning'
}

{ #category : #private }
MPinPinner >> outcomeOf: anUpdate for: anOccurrence [

	^ MPinChangeOutcome
		  status: 'pinned now'
		  note: anUpdate label , ' -> ' , anUpdate sha
]

{ #category : #private }
MPinPinner >> stopOf: anOccurrence [

	^ anOccurrence sourceStop
]

{ #category : #private }
MPinPinner >> updateFor: anOccurrence [

	^ MPinUpdate
		  label: (resolver refLabelFor: anOccurrence reference)
		  sha: (resolver resolve: anOccurrence reference)
		  kind: #ref
]

{ #category : #testing }
MPinPinner >> wants: anOccurrence [

	^ anOccurrence needsPin
]
