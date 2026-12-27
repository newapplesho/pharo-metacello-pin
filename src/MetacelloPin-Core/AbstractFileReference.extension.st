Extension { #name : #AbstractFileReference }

{ #category : #'*MetacelloPin-Core' }
AbstractFileReference >> mpinReplaceContents: aString [
	"Write through a temporary file next to me, so that a failed write cannot leave me empty
	or cut off."

	| temporary |
	temporary := self parent / (self basename , '.metacello-pin.tmp').
	temporary ensureDelete.
	temporary writeStreamDo: [ :stream | stream nextPutAll: aString ].
	self ensureDelete.
	temporary moveTo: self
]
