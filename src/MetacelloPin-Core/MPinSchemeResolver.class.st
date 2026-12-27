"
I resolve references to repositories on any supported host. I pass each one on to the resolver
for its scheme (`MPinResolver class>>scheme`), such as `MPinGitHubResolver` for `github://`,
and keep that resolver, so that it can reuse its answers.
"
Class {
	#name : #MPinSchemeResolver,
	#superclass : #MPinResolver,
	#instVars : [
		'resolvers'
	],
	#category : #'MetacelloPin-Core-Hosts'
}

{ #category : #resolving }
MPinSchemeResolver >> defaultBranchOf: aReference [

	^ (self resolverFor: aReference) defaultBranchOf: aReference
]

{ #category : #resolving }
MPinSchemeResolver >> fetch: aReference path: aPath at: aSha [

	^ (self resolverFor: aReference) fetch: aReference path: aPath at: aSha
]

{ #category : #resolving }
MPinSchemeResolver >> hasBranch: aReference [

	^ (self resolverFor: aReference) hasBranch: aReference
]

{ #category : #initialization }
MPinSchemeResolver >> initialize [

	super initialize.
	resolvers := Dictionary new
]

{ #category : #resolving }
MPinSchemeResolver >> listFiles: aReference path: aPath at: aSha [

	^ (self resolverFor: aReference) listFiles: aReference path: aPath at: aSha
]

{ #category : #resolving }
MPinSchemeResolver >> listTags: aReference [

	^ (self resolverFor: aReference) listTags: aReference
]

{ #category : #resolving }
MPinSchemeResolver >> resolveSha: aReference [

	^ (self resolverFor: aReference) resolveSha: aReference
]

{ #category : #private }
MPinSchemeResolver >> resolverFor: aReference [

	^ resolvers at: aReference scheme ifAbsentPut: [
		  (MPinResolver classFor: aReference)
			  ifNil: [ MPinError signal: 'no resolver for ' , aReference url ]
			  ifNotNil: [ :class | class new ] ]
]
