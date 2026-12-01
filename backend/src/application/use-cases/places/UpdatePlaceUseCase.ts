import { PlacePort } from '../../../domain/PlacePort';
import { Place } from '../../../domain/Place';

export class UpdatePlaceUseCase {
  constructor(private placePort: PlacePort) {}

  async execute(id: number, placeData: Partial<Place>): Promise<Place | null> {
    return this.placePort.update(id, placeData);
  }
}
